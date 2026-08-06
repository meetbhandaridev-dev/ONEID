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
      await _prepopulateDefaultDocumentsIfEmpty();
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

  Future<void> _prepopulateDefaultDocumentsIfEmpty() async {
    if (_box.isEmpty) {
      debugPrint("Pre-populating secure vault with default mock documents.");
      final defaults = [
        {
          'id': '1',
          'title': 'Aadhaar Card',
          'subTitle': 'Government of India',
          'number': 'XXXX XXXX 8921',
          'category': 'Identity',
          'colorValue': 0xFF5856D6, // Color(0xFF5856D6)
          'iconName': 'fingerprint',
          'holder': 'Rahul Sharma',
          'expiry': 'N/A',
          'issueDate': '12/04/2018',
        },
        {
          'id': '2',
          'title': 'PAN Card',
          'subTitle': 'Income Tax Department',
          'number': 'ABCDE1234F',
          'category': 'Finance',
          'colorValue': 0xFF34C759, // Color(0xFF34C759)
          'iconName': 'wallet',
          'holder': 'Rahul Sharma',
          'expiry': 'N/A',
          'issueDate': '25/08/2020',
        },
        {
          'id': '3',
          'title': 'Driving License',
          'subTitle': 'Ministry of Road Transport',
          'number': 'DL-1420220034567',
          'category': 'Travel',
          'colorValue': 0xFF30B0C7, // Color(0xFF30B0C7)
          'iconName': 'car',
          'holder': 'Rahul Sharma',
          'expiry': '15/09/2035',
          'issueDate': '16/09/2020',
        },
      ];

      for (var doc in defaults) {
        await _box.put(doc['id'], doc);
      }
    }
  }
}
