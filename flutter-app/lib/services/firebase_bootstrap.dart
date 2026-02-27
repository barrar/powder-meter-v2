import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_options.dart';

const _appCheckActivationTimeout = Duration(seconds: 8);
const _defaultWebAppCheckProvider = 'enterprise';

Future<void> initializeFirebase() async {
  PowderMeterFirebaseOptions.validateConfiguration();

  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: PowderMeterFirebaseOptions.currentPlatform,
    );
  }

  // Web App Check activation can occasionally stall if provider setup is misconfigured.
  // Never block app boot indefinitely waiting for App Check.
  await _activateAppCheckIfConfigured().timeout(
    _appCheckActivationTimeout,
    onTimeout: () {
      if (kDebugMode) {
        debugPrint(
          'Timed out activating Firebase App Check after '
          '${_appCheckActivationTimeout.inSeconds}s.',
        );
      }
    },
  );

  final auth = FirebaseAuth.instance;
  if (auth.currentUser == null) {
    try {
      await auth.signInAnonymously();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Anonymous auth is not configured yet: $error');
      }
    }
  }
}

Future<void> _activateAppCheckIfConfigured() async {
  final webRecaptchaSiteKey = const String.fromEnvironment(
    'FIREBASE_APPCHECK_RECAPTCHA_SITE_KEY',
  );
  final webAppCheckProvider = const String.fromEnvironment(
    'FIREBASE_APPCHECK_WEB_PROVIDER',
    defaultValue: _defaultWebAppCheckProvider,
  ).toLowerCase();

  if (kIsWeb && webRecaptchaSiteKey.trim().isEmpty) {
    throw StateError(
      'Missing required Firebase App Check configuration: '
      'FIREBASE_APPCHECK_RECAPTCHA_SITE_KEY.',
    );
  }

  try {
    if (kIsWeb) {
      final useRecaptchaV3 = webAppCheckProvider == 'v3';
      await FirebaseAppCheck.instance.activate(
        providerWeb: useRecaptchaV3
            ? ReCaptchaV3Provider(webRecaptchaSiteKey)
            : ReCaptchaEnterpriseProvider(webRecaptchaSiteKey),
      );
      return;
    }

    await FirebaseAppCheck.instance.activate(
      providerAndroid: const AndroidDebugProvider(),
      providerApple: const AppleDebugProvider(),
    );
  } catch (error) {
    if (kDebugMode) {
      debugPrint('Firebase App Check activation failed: $error');
    }
  }
}
