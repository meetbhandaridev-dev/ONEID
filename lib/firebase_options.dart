import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA-dummy-api-key-value',
    appId: '1:1234567890:web:dummy',
    messagingSenderId: '1234567890',
    projectId: 'oneid-dummy',
    authDomain: 'oneid-dummy.firebaseapp.com',
    storageBucket: 'oneid-dummy.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA-dummy-api-key-value',
    appId: '1:1234567890:android:dummy',
    messagingSenderId: '1234567890',
    projectId: 'oneid-dummy',
    storageBucket: 'oneid-dummy.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyA-dummy-api-key-value',
    appId: '1:1234567890:ios:dummy',
    messagingSenderId: '1234567890',
    projectId: 'oneid-dummy',
    storageBucket: 'oneid-dummy.appspot.com',
    iosBundleId: 'com.example.oneid',
  );
}
