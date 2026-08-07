import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

class DocumentLocalDataSource {
  static const String _boxName = 'secure_documents';
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      Hive.init(appDocDir.path);
      _isInitialized = true;
    } catch (e) {
      // In web or tests, getApplicationDocumentsDirectory might not work, fallback to initFlutter
      await Hive.initFlutter();
      _isInitialized = true;
    }

    if (!Hive.isBoxOpen(_boxName)) {
      await Hive.openBox(_boxName);
    }
  }

  Box get _box => Hive.box(_boxName);

  Future<List<Map<String, dynamic>>> getDocuments() async {
    await init();
    final List<Map<String, dynamic>> list = [];
    for (var value in _box.values) {
      if (value is Map) {
        list.add(Map<String, dynamic>.from(value));
      }
    }
    return list;
  }

  Future<void> saveDocument(Map<String, dynamic> doc) async {
    await init();
    await _box.put(doc['id'], doc);
  }

  Future<void> deleteDocument(String id) async {
    await init();
    await _box.delete(id);
  }

  Future<void> clearAll() async {
    await init();
    await _box.clear();
  }

}
