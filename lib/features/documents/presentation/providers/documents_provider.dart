import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oneid/core/services/notification_service.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';
import 'package:oneid/features/documents/data/datasources/document_local_datasource.dart';
import 'package:oneid/features/documents/data/datasources/document_storage_service.dart';
import 'package:oneid/features/documents/data/datasources/b2_storage_service.dart';

final documentLocalDataSourceProvider = Provider((ref) => DocumentLocalDataSource());
final documentStorageServiceProvider = Provider((ref) => DocumentStorageService());
final b2StorageServiceProvider = Provider((ref) => B2StorageService());


class DocumentsNotifier extends Notifier<List<Map<String, dynamic>>> {
  late final DocumentLocalDataSource _dataSource;
  StreamSubscription<QuerySnapshot>? _documentSubscription;

  @override
  List<Map<String, dynamic>> build() {
    _dataSource = ref.watch(documentLocalDataSourceProvider);
    
    final uid = ref.watch(authProvider.select((state) => state.user?.uid));
    
    _loadDocuments(uid);
    _listenToDocuments(uid);
    
    ref.onDispose(() {
      _documentSubscription?.cancel();
    });
    
    return [];
  }

  void _checkDocumentExpirations(List<Map<String, dynamic>> docs) {
    try {
      final now = DateTime.now();
      for (var doc in docs) {
        final title = doc['title']?.toString() ?? 'Document';
        final expiryStr = doc['expiryDate']?.toString() ?? doc['validity']?.toString();
        if (expiryStr != null && expiryStr.isNotEmpty) {
          DateTime? expiryDate;
          try {
            if (expiryStr.contains('/')) {
              final parts = expiryStr.split('/');
              if (parts.length == 3) {
                expiryDate = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
              }
            } else {
              expiryDate = DateTime.tryParse(expiryStr);
            }
          } catch (_) {}

          if (expiryDate != null) {
            final diffDays = expiryDate.difference(now).inDays;
            if (diffDays >= 0 && diffDays <= 30) {
              NotificationService.instance.showExpiryAlert(
                id: doc['id'].hashCode,
                title: "⚠️ ONEID Expiry Warning!",
                body: "Your document '$title' is expiring in $diffDays days (on $expiryStr)!",
              );
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Failed to run document expiry alerts check: $e");
    }
  }

  Future<void> _loadDocuments([String? uid]) async {
    // 1. Load local documents first for instant UI
    final docs = await _dataSource.getDocuments();
    state = docs;
    _checkDocumentExpirations(docs);

    final targetUid = uid ?? ref.read(authProvider).user?.uid;

    // 2. Fetch and sync from Firestore in background
    if (targetUid != null) {
      try {
        final querySnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(targetUid)
            .collection('documents')
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          // Clear local if remote has items to sync (keep Firestore as source of truth)
          await _dataSource.clearAll();
          for (var doc in querySnapshot.docs) {
            await _dataSource.saveDocument(doc.data());
          }
          final updatedDocs = await _dataSource.getDocuments();
          state = updatedDocs;
          _checkDocumentExpirations(updatedDocs);
        }
      } catch (e) {
        debugPrint("Firestore initial fetch failed: $e");
      }
    }
  }

  void _listenToDocuments(String? uid) {
    _documentSubscription?.cancel();
    if (uid != null) {
      _documentSubscription = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('documents')
          .snapshots()
          .listen((snapshot) async {
            // Sync Firestore state with Hive local vault real-time
            await _dataSource.clearAll();
            for (var doc in snapshot.docs) {
              await _dataSource.saveDocument(doc.data());
            }
            final updatedDocs = await _dataSource.getDocuments();
            state = updatedDocs;
            _checkDocumentExpirations(updatedDocs);
          }, onError: (e) {
            debugPrint("Firestore documents stream failed: $e");
          });
    }
  }

  Future<void> addDocument(Map<String, dynamic> doc, {String? localFilePath, String? fileType}) async {
    final updatedDoc = Map<String, dynamic>.from(doc);
    
    // Save to Firestore and Firebase Storage
    try {
      final uid = ref.read(authProvider).user?.uid;
      if (uid != null) {
        if (localFilePath != null) {
          final b2Storage = ref.read(b2StorageServiceProvider);
          final cloudPath = await b2Storage.uploadFile(
            filePath: localFilePath,
            documentId: doc['id'].toString(),
            fileType: fileType ?? 'image',
            userId: uid,
          );
          
          updatedDoc['localFilePath'] = localFilePath;
          if (cloudPath != null) {
            // Retrieve secure temporary presigned download link
            final cloudUrl = await b2Storage.getSecureDownloadUrl(cloudPath);
            updatedDoc['cloudFileUrl'] = cloudUrl;
          }
        }

        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('documents')
            .doc(updatedDoc['id'].toString())
            .set(updatedDoc);
      }
    } catch (e) {
      debugPrint("Failed to upload document to Firestore/Storage: $e");
    }

    // Save locally
    await _dataSource.saveDocument(updatedDoc);

    await _loadDocuments();
  }

  Future<void> updateDocument(String id, Map<String, dynamic> updatedDoc) async {
    try {
      final uid = ref.read(authProvider).user?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('documents')
            .doc(id)
            .set(updatedDoc, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint("Failed to update document in Firestore: $e");
    }

    await _dataSource.saveDocument(updatedDoc);
    await _loadDocuments();
  }

  Future<void> deleteDocument(String id) async {
    // Delete locally
    await _dataSource.deleteDocument(id);

    // Delete from Firestore
    try {
      final uid = ref.read(authProvider).user?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('documents')
            .doc(id)
            .delete();
      }
    } catch (e) {
      debugPrint("Failed to delete document from Firestore: $e");
    }

    await _loadDocuments();
  }

  /// Refreshes all documents from Firestore database (linked with B2 references)
  Future<void> refreshDocuments() async {
    try {
      final uid = ref.read(authProvider).user?.uid;
      if (uid != null) {
        final querySnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('documents')
            .get();

        // Overwrite local Hive data with Firestore sync data
        await _dataSource.clearAll();
        for (var doc in querySnapshot.docs) {
          await _dataSource.saveDocument(doc.data());
        }
      }
    } catch (e) {
      debugPrint("Manual refresh Firestore sync failed: $e");
    } finally {
      // Reload states into provider state
      final docs = await _dataSource.getDocuments();
      state = docs;
    }
  }
}

final documentsProvider = NotifierProvider<DocumentsNotifier, List<Map<String, dynamic>>>(() {
  return DocumentsNotifier();
});
