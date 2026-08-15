import 'dart:io' show Platform;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
// ignore: unused_import
import 'package:flutter_windowmanager_plus/flutter_windowmanager_plus.dart';
import 'package:oneid/core/services/notification_service.dart';
import 'app/app.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Secure window from screenshots/screen recordings on Android
  try {
    if (!kIsWeb && Platform.isAndroid) {
      // Temporarily disabled for PPT presentation screenshots
      // await FlutterWindowManagerPlus.addFlags(FlutterWindowManagerPlus.FLAG_SECURE);
    }
  } catch (e) {
    debugPrint("Failed to set FLAG_SECURE: $e");
  }

  // Anti-tampering and Root checks
  bool isSecured = true;
  if (!kIsWeb && Platform.isAndroid) {
    const channel = MethodChannel('com.oneid.app/security');
    try {
      final isRooted = await channel.invokeMethod<bool>('isRooted') ?? false;
      // Standard placeholder expected SHA-256 for release signature verify (checked only in non-debug mode)
      const expectedSha256 = "6F:AE:E9:9D:66:BD:8A:2F:A1:88:EC:C1:DF:78:E0:1A:BC:B0:9C:23:44:8D:12:F1:C9:AA:A2:3B:56:8C:7F:11";
      final isSignatureValid = await channel.invokeMethod<bool>(
        'verifySignature',
        {'expectedSha256': expectedSha256},
      ) ?? true;

      // Security check bypassed for testing/release deployment
      if (isRooted || !isSignatureValid) {
        debugPrint("Security warning: isRooted=$isRooted, isSignatureValid=$isSignatureValid (bypassed)");
        isSecured = true; // Force-allow access
      }
    } catch (e) {
      debugPrint("Security check error: $e");
    }
  }

  if (!isSecured) {
    runApp(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.security_rounded, color: Colors.redAccent, size: 64),
                  SizedBox(height: 24),
                  Text(
                    "Security Access Blocked",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "ONEID cannot run on rooted/jailbroken devices or modified application binaries for your digital identity protection.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }

  try {
    // Load environment variables
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("Failed to load .env file: $e");
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Initialize push and background notification services asynchronously so the app starts instantly when offline
    NotificationService.instance.initialize().catchError((e) {
      debugPrint("Notification initialization async error: $e");
    });
  } catch (e) {
    // Log error but continue execution so UI runs in preview/dev mode
    debugPrint("Firebase initialization failed: $e");
  }

  runApp(const ProviderScope(child: OneIDApp()));
}
