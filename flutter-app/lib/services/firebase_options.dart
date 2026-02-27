import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class PowderMeterFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    validateConfiguration();
    final config = _FirebaseEnvConfig.load();

    if (kIsWeb) {
      return config.web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return config.android;
      case TargetPlatform.iOS:
        return config.ios;
      case TargetPlatform.macOS:
        return config.macos;
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return config.web;
    }
  }

  static void validateConfiguration() {
    final config = _FirebaseEnvConfig.load();
    final missing = config.missingKeysForCurrentPlatform(
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
    );

    if (missing.isEmpty) {
      return;
    }

    throw StateError(
      'Missing required Firebase configuration: ${missing.join(', ')}. '
      'Provide these values via --dart-define or --dart-define-from-file.',
    );
  }
}

class _FirebaseEnvConfig {
  const _FirebaseEnvConfig({
    required this.projectId,
    required this.messagingSenderId,
    required this.storageBucket,
    required this.databaseUrl,
    required this.measurementId,
    required this.authDomain,
    required this.webApiKey,
    required this.webAppId,
    required this.androidApiKey,
    required this.androidAppId,
    required this.iosApiKey,
    required this.iosAppId,
    required this.iosBundleId,
  });

  factory _FirebaseEnvConfig.load() {
    return const _FirebaseEnvConfig(
      projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
      messagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID'),
      storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
      databaseUrl: String.fromEnvironment('FIREBASE_DATABASE_URL'),
      measurementId: String.fromEnvironment('FIREBASE_MEASUREMENT_ID'),
      authDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
      webApiKey: String.fromEnvironment('FIREBASE_WEB_API_KEY'),
      webAppId: String.fromEnvironment('FIREBASE_WEB_APP_ID'),
      androidApiKey: String.fromEnvironment('FIREBASE_ANDROID_API_KEY'),
      androidAppId: String.fromEnvironment('FIREBASE_ANDROID_APP_ID'),
      iosApiKey: String.fromEnvironment('FIREBASE_IOS_API_KEY'),
      iosAppId: String.fromEnvironment('FIREBASE_IOS_APP_ID'),
      iosBundleId: String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
    );
  }

  final String projectId;
  final String messagingSenderId;
  final String storageBucket;
  final String databaseUrl;
  final String measurementId;
  final String authDomain;
  final String webApiKey;
  final String webAppId;
  final String androidApiKey;
  final String androidAppId;
  final String iosApiKey;
  final String iosAppId;
  final String iosBundleId;

  List<String> missingKeysForCurrentPlatform({
    required bool isWeb,
    required TargetPlatform platform,
  }) {
    final missing = <String>[];

    void requireValue(String value, String key) {
      if (value.trim().isEmpty) {
        missing.add(key);
      }
    }

    requireValue(projectId, 'FIREBASE_PROJECT_ID');
    requireValue(messagingSenderId, 'FIREBASE_MESSAGING_SENDER_ID');
    requireValue(storageBucket, 'FIREBASE_STORAGE_BUCKET');

    if (isWeb) {
      requireValue(webApiKey, 'FIREBASE_WEB_API_KEY');
      requireValue(webAppId, 'FIREBASE_WEB_APP_ID');
      requireValue(authDomain, 'FIREBASE_AUTH_DOMAIN');
      return missing;
    }

    switch (platform) {
      case TargetPlatform.android:
        requireValue(androidApiKey, 'FIREBASE_ANDROID_API_KEY');
        requireValue(androidAppId, 'FIREBASE_ANDROID_APP_ID');
        return missing;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        requireValue(iosApiKey, 'FIREBASE_IOS_API_KEY');
        requireValue(iosAppId, 'FIREBASE_IOS_APP_ID');
        requireValue(iosBundleId, 'FIREBASE_IOS_BUNDLE_ID');
        return missing;
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        requireValue(webApiKey, 'FIREBASE_WEB_API_KEY');
        requireValue(webAppId, 'FIREBASE_WEB_APP_ID');
        requireValue(authDomain, 'FIREBASE_AUTH_DOMAIN');
        return missing;
    }
  }

  FirebaseOptions get web => FirebaseOptions(
    apiKey: _clean(webApiKey),
    appId: _clean(webAppId),
    messagingSenderId: _clean(messagingSenderId),
    projectId: _clean(projectId),
    authDomain: _clean(authDomain),
    databaseURL: _optional(databaseUrl),
    storageBucket: _clean(storageBucket),
    measurementId: _optional(measurementId),
  );

  FirebaseOptions get android => FirebaseOptions(
    apiKey: _clean(androidApiKey),
    appId: _clean(androidAppId),
    messagingSenderId: _clean(messagingSenderId),
    projectId: _clean(projectId),
    databaseURL: _optional(databaseUrl),
    storageBucket: _clean(storageBucket),
  );

  FirebaseOptions get ios => FirebaseOptions(
    apiKey: _clean(iosApiKey),
    appId: _clean(iosAppId),
    messagingSenderId: _clean(messagingSenderId),
    projectId: _clean(projectId),
    databaseURL: _optional(databaseUrl),
    storageBucket: _clean(storageBucket),
    iosBundleId: _clean(iosBundleId),
  );

  FirebaseOptions get macos => FirebaseOptions(
    apiKey: _clean(iosApiKey),
    appId: _clean(iosAppId),
    messagingSenderId: _clean(messagingSenderId),
    projectId: _clean(projectId),
    databaseURL: _optional(databaseUrl),
    storageBucket: _clean(storageBucket),
    iosBundleId: _clean(iosBundleId),
  );

  String _clean(String value) => value.trim();

  String? _optional(String value) {
    final cleaned = value.trim();
    if (cleaned.isEmpty) {
      return null;
    }
    return cleaned;
  }
}
