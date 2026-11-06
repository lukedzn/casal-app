// File generated for casal-fe207 from google-services.json
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return android;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyChTxsNiu6E98EZKQxe0Gm80szQjfv9iRM',
    appId: '1:809828008803:android:06d059faea21283ef78956',
    messagingSenderId: '809828008803',
    projectId: 'casal-fe207',
    storageBucket: 'casal-fe207.firebasestorage.app',
  );
}
