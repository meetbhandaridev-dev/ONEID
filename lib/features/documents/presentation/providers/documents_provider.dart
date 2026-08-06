import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';
import 'package:oneid/features/documents/data/datasources/document_local_datasource.dart';

final documentLocalDataSourceProvider = Provider((ref) => DocumentLocalDataSource());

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

  Future<void> addDocument(Map<String, dynamic> doc) async {
    // Save locally
    await _dataSource.saveDocument(doc);
    
    // Save to Firestore
    try {
      final uid = ref.read(authProvider).user?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('documents')
            .doc(doc['id'].toString())
            .set(doc);
      }
    } catch (e) {
      debugPrint("Failed to upload document to Firestore: $e");
    }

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
}

final documentsProvider = NotifierProvider<DocumentsNotifier, List<Map<String, dynamic>>>(() {
  return DocumentsNotifier();
});
