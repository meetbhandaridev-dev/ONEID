import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oneid/core/services/notification_service.dart';
import 'app/app.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Initialize push and background notification services
    await NotificationService.instance.initialize();
  } catch (e) {
    // Log error but continue execution so UI runs in preview/dev mode
    debugPrint("Firebase initialization failed: $e");
  }

  runApp(const ProviderScope(child: OneIDApp()));
}
