import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api_client.dart';

class NotificationService {
  NotificationService(this._apiClient);

  final PowderMeterApiClient _apiClient;

  Future<void> initialize({required VoidCallback onOpenInbox}) async {
    if (kIsWeb) {
      return;
    }

    final platform = defaultTargetPlatform;
    final isMobile = platform == TargetPlatform.android || platform == TargetPlatform.iOS;
    if (!isMobile) {
      return;
    }
    final platformName = platform == TargetPlatform.iOS ? 'ios' : 'android';

    final messaging = FirebaseMessaging.instance;

    await messaging.requestPermission(alert: true, badge: true, sound: true);

    final token = await messaging.getToken();
    if (token != null && token.isNotEmpty) {
      await _registerToken(token: token, platform: platformName);
    }

    FirebaseMessaging.onMessageOpenedApp.listen((_) {
      onOpenInbox();
    });

    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      onOpenInbox();
    }

    messaging.onTokenRefresh.listen((nextToken) async {
      await _registerToken(token: nextToken, platform: platformName);
    });
  }

  Future<void> _registerToken({required String token, required String platform}) async {
    final prefs = await SharedPreferences.getInstance();
    final existingDeviceId = prefs.getString('device_id');
    final deviceId = existingDeviceId ?? DateTime.now().microsecondsSinceEpoch.toString();

    if (existingDeviceId == null) {
      await prefs.setString('device_id', deviceId);
    }

    await _apiClient.registerDevice(
      deviceId: deviceId,
      fcmToken: token,
      platform: platform,
    );
  }
}
