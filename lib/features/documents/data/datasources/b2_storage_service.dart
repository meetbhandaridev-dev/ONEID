import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:minio/minio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class B2StorageService {
  late final Minio _minio;
  final String _bucketName = dotenv.get('B2_BUCKET_NAME', fallback: 'oneid-app');

  B2StorageService() {
    _minio = Minio(
      endPoint: dotenv.get('B2_ENDPOINT', fallback: 's3.us-east-005.backblazeb2.com'),
      accessKey: dotenv.get('B2_ACCESS_KEY', fallback: '005429d736b552b0000000001'),
      secretKey: dotenv.get('B2_SECRET_KEY', fallback: 'K005/gN97mWdqdzu5jrFqLlmVRppFLY'),
      useSSL: true,
    );
  }

  /// Uploads a local file to the private Backblaze B2 bucket
  Future<String?> uploadFile({
    required String filePath,
    required String documentId,
    required String userId,
    required String fileType,
  }) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        debugPrint("B2 Upload Error: File does not exist at $filePath");
        return null;
      }

      final extension = fileType == 'pdf' ? 'pdf' : 'jpg';
      final objectName = 'users/$userId/documents/$documentId/file.$extension';

      final size = await file.length();
      final stream = file.openRead().map((chunk) => Uint8List.fromList(chunk));

      debugPrint(
        "Uploading $objectName to Backblaze B2 bucket $_bucketName...",
      );
      await _minio.putObject(_bucketName, objectName, stream, size: size);

      debugPrint("Successfully uploaded to B2: $objectName");
      return objectName;
    } catch (e) {
      debugPrint("Backblaze B2 Upload Error: $e");
      return null;
    }
  }

  /// Generates a secure, temporary (presigned) download URL for the private document
  Future<String> getSecureDownloadUrl(String objectName) async {
    try {
      // Temporary URL valid for 1 hour (3600 seconds)
      final url = await _minio.presignedGetObject(
        _bucketName,
        objectName,
        expires: 3600,
      );
      return url;
    } catch (e) {
      debugPrint("B2 Presigned URL Generation Error: $e");
      return '';
    }
  }
}
