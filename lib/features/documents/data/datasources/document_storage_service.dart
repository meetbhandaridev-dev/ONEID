import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';

class DocumentStorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Compresses an image file before upload. Targets JPEG 75% quality.
  Future<File?> compressImage(File file) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final targetPath = '${tempDir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final result = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: 75,
        format: CompressFormat.jpeg,
      );

      if (result != null) {
        final compressedFile = File(result.path);
        debugPrint('Image compressed successfully. Size: ${await compressedFile.length()} bytes');
        return compressedFile;
      }
    } catch (e) {
      debugPrint('Image compression failed: $e');
    }
    return null;
  }

  /// Uploads a file (PDF or Image) to Firebase Storage.
  /// If it is an image, it compresses it first.
  /// If it is a PDF, it enforces a 3MB size limit.
  Future<String?> uploadFile({
    required String filePath,
    required String userId,
    required String documentId,
    required String fileType, // 'image' or 'pdf'
  }) async {
    final file = File(filePath);

    if (!await file.exists()) {
      throw Exception('File does not exist at path: $filePath');
    }

    File fileToUpload = file;

    if (fileType == 'image') {
      final compressed = await compressImage(file);
      if (compressed != null) {
        fileToUpload = compressed;
      }
    } else if (fileType == 'pdf') {
      final sizeInBytes = await file.length();
      final sizeInMb = sizeInBytes / (1024 * 1024);
      if (sizeInMb > 3.0) {
        throw Exception('PDF size exceeds 3MB limit. Please upload a smaller file.');
      }
    }

    try {
      // Define path: /users/{userId}/documents/{documentId}/file.{extension}
      final extension = fileType == 'image' ? 'jpg' : 'pdf';
      final storagePath = 'users/$userId/documents/$documentId/file.$extension';
      
      final ref = _storage.ref().child(storagePath);
      final uploadTask = await ref.putFile(
        fileToUpload,
        SettableMetadata(contentType: fileType == 'image' ? 'image/jpeg' : 'application/pdf'),
      );

      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      debugPrint('Firebase Storage upload failed: $e');
      rethrow;
    }
  }
}
