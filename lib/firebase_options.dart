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
    apiKey: 'AIzaSyDvHDAxSGydtEiFtu6ahxZiaE91IAlOAt4',
    appId: '1:524470690039:web:864e5d777a2384bbea73f2',
    messagingSenderId: '524470690039',
    projectId: 'oneid-d6720',
    authDomain: 'oneid-d6720.firebaseapp.com',
    storageBucket: 'oneid-d6720.firebasestorage.app',
    measurementId: 'G-DV9GFNZR64',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDjh6Oo49kKY5OIPV5q8usDLC1ae3L3KaY',
    appId: '1:524470690039:android:69a45f30c34a3b05ea73f2',
    messagingSenderId: '524470690039',
    projectId: 'oneid-d6720',
    storageBucket: 'oneid-d6720.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDEq-NszfbZ0Muh6Uwiu1XHAlWnCmCA4Yo',
    appId: '1:524470690039:ios:05ec6c8f9f3c935fea73f2',
    messagingSenderId: '524470690039',
    projectId: 'oneid-d6720',
    storageBucket: 'oneid-d6720.firebasestorage.app',
    iosBundleId: 'com.example.oneid',
  );
}
