import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_options.dart';

const _defaultAndroidAppCheckProvider = 'play_integrity';
const _defaultAppleAppCheckProvider = 'app_attest_with_device_check_fallback';

Future<void> initializeFirebase() async {
  final options = PowderMeterFirebaseOptions.currentPlatformOptions;

  if (Firebase.apps.isEmpty) {
    if (options == null) {
      await Firebase.initializeApp();
    } else {
      await Firebase.initializeApp(options: options);
    }
  }

  if (!kIsWeb) {
    await _activateNativeAppCheck();
  }

  await _ensureAnonymousAuth();
}

Future<void> _activateNativeAppCheck() async {
  try {
    final androidProvider = _resolveAndroidAppCheckProvider();
    final appleProvider = _resolveAppleAppCheckProvider();

    await FirebaseAppCheck.instance.activate(
      providerAndroid: androidProvider,
      providerApple: appleProvider,
    );
    await FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(true);
  } catch (error) {
    if (kDebugMode) {
      debugPrint(
        'Firebase App Check activation failed: $error. '
        'If App Check enforcement is enabled, Firebase reads can return '
        'permission denied until a valid token is available.',
      );
    }
  }
}

Future<void> _ensureAnonymousAuth() async {
  final auth = FirebaseAuth.instance;
  var user = auth.currentUser;

  if (user != null && !user.isAnonymous) {
    await auth.signOut();
    user = null;
  }

  if (user == null) {
    await auth.signInAnonymously();
    return;
  }

  try {
    await user.getIdToken(true);
  } on FirebaseAuthException {
    await auth.signOut();
    await auth.signInAnonymously();
  }
}

AndroidAppCheckProvider _resolveAndroidAppCheckProvider() {
  final configuredProvider = const String.fromEnvironment(
    'FIREBASE_APPCHECK_ANDROID_PROVIDER',
  ).trim().toLowerCase();
  final provider = configuredProvider.isEmpty
      ? (kDebugMode ? 'debug' : _defaultAndroidAppCheckProvider)
      : configuredProvider;
  final debugToken = const String.fromEnvironment(
    'FIREBASE_APPCHECK_ANDROID_DEBUG_TOKEN',
  ).trim();

  switch (provider) {
    case 'debug':
      if (debugToken.isEmpty) {
        return const AndroidDebugProvider();
      }
      return AndroidDebugProvider(debugToken: debugToken);
    case 'play_integrity':
    case 'playintegrity':
      return const AndroidPlayIntegrityProvider();
    default:
      throw StateError(
        'Unsupported FIREBASE_APPCHECK_ANDROID_PROVIDER="$provider". '
        'Use "debug" or "play_integrity".',
      );
  }
}

AppleAppCheckProvider _resolveAppleAppCheckProvider() {
  final configuredProvider = const String.fromEnvironment(
    'FIREBASE_APPCHECK_APPLE_PROVIDER',
  ).trim().toLowerCase();
  final provider = configuredProvider.isEmpty
      ? (kDebugMode ? 'debug' : _defaultAppleAppCheckProvider)
      : configuredProvider;
  final debugToken = const String.fromEnvironment(
    'FIREBASE_APPCHECK_APPLE_DEBUG_TOKEN',
  ).trim();

  switch (provider) {
    case 'debug':
      if (debugToken.isEmpty) {
        return const AppleDebugProvider();
      }
      return AppleDebugProvider(debugToken: debugToken);
    case 'device_check':
    case 'devicecheck':
      return const AppleDeviceCheckProvider();
    case 'app_attest':
    case 'appattest':
      return const AppleAppAttestProvider();
    case 'app_attest_with_device_check_fallback':
    case 'appattestwithdevicecheckfallback':
    case 'app_attest_fallback':
      return const AppleAppAttestWithDeviceCheckFallbackProvider();
    default:
      throw StateError(
        'Unsupported FIREBASE_APPCHECK_APPLE_PROVIDER="$provider". '
        'Use "debug", "device_check", "app_attest", or '
        '"app_attest_with_device_check_fallback".',
      );
  }
}
