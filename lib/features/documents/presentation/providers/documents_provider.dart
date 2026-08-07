import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';
import 'package:oneid/features/documents/data/datasources/document_local_datasource.dart';
import 'package:oneid/features/documents/data/datasources/document_storage_service.dart';
import 'package:oneid/features/documents/data/datasources/b2_storage_service.dart';

final documentLocalDataSourceProvider = Provider((ref) => DocumentLocalDataSource());
final documentStorageServiceProvider = Provider((ref) => DocumentStorageService());
final b2StorageServiceProvider = Provider((ref) => B2StorageService());


class DocumentsNotifier extends Notifier<List<Map<String, dynamic>>> {
  late final DocumentLocalDataSource _dataSource;

  @override
  List<Map<String, dynamic>> build() {
    _dataSource = ref.watch(documentLocalDataSourceProvider);
    _loadDocuments();
    return [];
  }

  Future<void> _loadDocuments() async {
    // 1. Load local documents first for instant UI
    final docs = await _dataSource.getDocuments();
    state = docs;

    // 2. Fetch and sync from Firestore in background
    try {
      final uid = ref.read(authProvider).user?.uid;
      if (uid != null) {
        final querySnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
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
        }
      }
    } catch (e) {
      debugPrint("Firestore sync failed: $e");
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
