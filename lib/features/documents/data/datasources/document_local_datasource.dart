import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

class DocumentLocalDataSource {
  static const String _boxName = 'secure_documents';
  bool _isInitialized = false;

  static const _secureStorage = FlutterSecureStorage();
  static const _keyName = 'hive_encryption_key';

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      Hive.init(appDocDir.path);
    } catch (e) {
      // In web or tests, getApplicationDocumentsDirectory might not work, fallback to initFlutter
      await Hive.initFlutter();
    }

    // Get or generate encryption key securely
    List<int> encryptionKey;
    try {
      final containsKey = await _secureStorage.containsKey(key: _keyName);
      if (!containsKey) {
        final key = Hive.generateSecureKey();
        await _secureStorage.write(
          key: _keyName,
          value: base64UrlEncode(key),
        );
      }
      final keyString = await _secureStorage.read(key: _keyName);
      encryptionKey = base64Url.decode(keyString!);
    } catch (e) {
      debugPrint("Secure storage error, fallback to unencrypted: $e");
      encryptionKey = [];
    }

    if (!Hive.isBoxOpen(_boxName)) {
      if (encryptionKey.isNotEmpty) {
        try {
          await Hive.openBox(
            _boxName,
            encryptionCipher: HiveAesCipher(encryptionKey),
          );
        } catch (e) {
          debugPrint("Failed to open encrypted box, attempting normal open: $e");
          await Hive.openBox(_boxName);
        }
      } else {
        await Hive.openBox(_boxName);
      }
    }
    _isInitialized = true;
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
