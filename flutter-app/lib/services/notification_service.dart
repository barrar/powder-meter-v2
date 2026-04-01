import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  NotificationService({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
    required SharedPreferences preferences,
  }) : _firestore = firestore,
       _auth = auth,
       _preferences = preferences;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final SharedPreferences _preferences;

  Future<void> initialize({required VoidCallback onOpenInbox}) async {
    if (kIsWeb) {
      return;
    }

    final platform = defaultTargetPlatform;
    final isMobile =
        platform == TargetPlatform.android || platform == TargetPlatform.iOS;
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

  Future<void> _registerToken({
    required String token,
    required String platform,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      if (kDebugMode) {
        debugPrint(
          'Skipping token registration because no Firebase user is signed in.',
        );
      }
      return;
    }

    final existingDeviceId = _preferences.getString('device_id');
    final deviceId =
        existingDeviceId ?? DateTime.now().microsecondsSinceEpoch.toString();

    if (existingDeviceId == null) {
      await _preferences.setString('device_id', deviceId);
    }

    final doc = _firestore.doc('users/$uid/devices/$deviceId');
    final existing = await doc.get();
    final payload = <String, dynamic>{
      'deviceId': deviceId,
      'fcmToken': token,
      'platform': platform,
      'enabled': true,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (!existing.exists) {
      payload['createdAt'] = FieldValue.serverTimestamp();
    }

    await doc.set(payload, SetOptions(merge: true));
  }
}
