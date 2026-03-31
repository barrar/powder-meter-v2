import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../domain/alert_inbox_item.dart';
import '../domain/alert_rule.dart';
import '../domain/forecast_location.dart';
import '../domain/forecast_point.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class PowderMeterApiClient {
  PowderMeterApiClient({required Dio dio, required FirebaseAuth auth})
    : _dio = dio,
      _auth = auth {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final user = _auth.currentUser;
          if (user != null) {
            final token = await user.getIdToken();
            options.headers['Authorization'] = 'Bearer $token';
          }

          final appCheckToken = await _resolveAppCheckToken();
          if (appCheckToken == null || appCheckToken.isEmpty) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.unknown,
                message:
                    'Unable to obtain Firebase App Check token. '
                    'For Android release builds, verify Play Integrity is '
                    'enabled in Firebase App Check, SHA-256 fingerprints are '
                    'registered, and the app is installed from Google Play.',
              ),
            );
            return;
          }

          options.headers['X-Firebase-AppCheck'] = appCheckToken;
          handler.next(options);
        },
      ),
    );
  }

  static const int _appCheckTokenLookupAttempts = 3;
  static const Duration _appCheckTokenRetryDelay = Duration(milliseconds: 800);

  final Dio _dio;
  final FirebaseAuth _auth;

  static String get defaultBaseUrl {
    const fromEnv = String.fromEnvironment('POWDER_METER_API_BASE_URL');
    if (fromEnv.isNotEmpty) {
      return fromEnv;
    }
    return 'https://us-central1-powder-meter-84ac5.cloudfunctions.net/api';
  }

  Future<LocationsPayload> getLocations() async {
    final response = await _request(
      () => _dio.get<Map<String, dynamic>>('/v1/locations'),
    );
    return LocationsPayload.fromJson(response.data ?? const {});
  }

  Future<ForecastResponse> getForecast(String locationId) async {
    final response = await _request(
      () => _dio.get<Map<String, dynamic>>(
        '/v1/forecast',
        queryParameters: <String, dynamic>{'locationId': locationId},
      ),
    );

    return ForecastResponse.fromJson(response.data ?? const {});
  }

  Future<List<AlertRule>> getAlertRules() async {
    final response = await _request(
      () => _dio.get<Map<String, dynamic>>('/v1/alert-rules'),
    );
    final payload = response.data ?? const <String, dynamic>{};

    return (payload['rules'] as List<dynamic>? ?? const <dynamic>[])
        .map((rule) => AlertRule.fromJson(rule as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<AlertRule> upsertAlertRule(AlertRule rule) async {
    final response = await _request(
      () => _dio.put<Map<String, dynamic>>(
        '/v1/alert-rules/${rule.id}',
        data: rule.toJsonBody(),
      ),
    );
    final payload = response.data ?? const <String, dynamic>{};
    return AlertRule.fromJson(payload['rule'] as Map<String, dynamic>);
  }

  Future<AlertInboxResponse> getInbox({String? cursor}) async {
    final queryParameters = <String, dynamic>{'limit': 25};
    if (cursor != null) {
      queryParameters['cursor'] = cursor;
    }

    final response = await _request(
      () => _dio.get<Map<String, dynamic>>(
        '/v1/alerts/inbox',
        queryParameters: queryParameters,
      ),
    );

    return AlertInboxResponse.fromJson(response.data ?? const {});
  }

  Future<void> registerDevice({
    required String deviceId,
    required String fcmToken,
    required String platform,
  }) async {
    final body = <String, dynamic>{
      'deviceId': deviceId,
      'fcmToken': fcmToken,
      'platform': platform,
    };

    await _request(() => _dio.post<void>('/v1/devices/register', data: body));
  }

  Future<void> unregisterDevice({String? deviceId, String? fcmToken}) async {
    final body = <String, dynamic>{};
    if (deviceId != null) {
      body['deviceId'] = deviceId;
    }
    if (fcmToken != null) {
      body['fcmToken'] = fcmToken;
    }

    await _request(() => _dio.post<void>('/v1/devices/unregister', data: body));
  }

  Future<Response<T>> _request<T>(
    Future<Response<T>> Function() execute,
  ) async {
    try {
      return await execute();
    } on DioException catch (error) {
      final data = error.response?.data;
      String message = error.message ?? 'Request failed';

      if (data is Map<String, dynamic>) {
        final wrappedError = data['error'];
        if (wrappedError is Map<String, dynamic>) {
          message = (wrappedError['message'] as String?) ?? message;
        }
      }

      throw ApiException(message, statusCode: error.response?.statusCode);
    }
  }

  Future<String?> _resolveAppCheckToken() async {
    for (
      var attempt = 0;
      attempt < _appCheckTokenLookupAttempts;
      attempt += 1
    ) {
      try {
        final token = await FirebaseAppCheck.instance.getToken(attempt > 0);
        if (token != null && token.isNotEmpty) {
          return token;
        }
      } catch (error) {
        if (kDebugMode) {
          debugPrint('Firebase App Check token lookup failed: $error');
        }
      }

      if (attempt + 1 < _appCheckTokenLookupAttempts) {
        await Future<void>.delayed(_appCheckTokenRetryDelay);
      }
    }

    if (kDebugMode) {
      debugPrint(
        'Firebase App Check token unavailable after '
        '$_appCheckTokenLookupAttempts attempts.',
      );
    }

    return null;
  }
}
