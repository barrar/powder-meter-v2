import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class PowderMeterFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'REDACTED_FIREBASE_WEB_API_KEY',
    appId: '1:967074858086:web:b5625392426f90bf0e19a7',
    messagingSenderId: '967074858086',
    projectId: 'powder-meter-84ac5',
    authDomain: 'powder-meter-84ac5.firebaseapp.com',
    databaseURL: 'https://powder-meter-84ac5-default-rtdb.firebaseio.com',
    storageBucket: 'powder-meter-84ac5.firebasestorage.app',
    measurementId: 'G-RBTNW360M8',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REDACTED_FIREBASE_ANDROID_API_KEY',
    appId: '1:967074858086:android:848e02b0b8f290720e19a7',
    messagingSenderId: '967074858086',
    projectId: 'powder-meter-84ac5',
    databaseURL: 'https://powder-meter-84ac5-default-rtdb.firebaseio.com',
    storageBucket: 'powder-meter-84ac5.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'REDACTED_FIREBASE_IOS_API_KEY',
    appId: '1:967074858086:ios:b11fe115cfa9f3cb0e19a7',
    messagingSenderId: '967074858086',
    projectId: 'powder-meter-84ac5',
    databaseURL: 'https://powder-meter-84ac5-default-rtdb.firebaseio.com',
    storageBucket: 'powder-meter-84ac5.firebasestorage.app',
    iosBundleId: 'com.example.powderMeterFlutter',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'REDACTED_FIREBASE_IOS_API_KEY',
    appId: '1:967074858086:ios:b11fe115cfa9f3cb0e19a7',
    messagingSenderId: '967074858086',
    projectId: 'powder-meter-84ac5',
    databaseURL: 'https://powder-meter-84ac5-default-rtdb.firebaseio.com',
    storageBucket: 'powder-meter-84ac5.firebasestorage.app',
    iosBundleId: 'com.example.powderMeterFlutter',
  );

}