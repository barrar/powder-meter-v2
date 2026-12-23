import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/static_locations.dart';
import '../../../domain/forecast_point.dart';
import '../../locations/state/location_state.dart';
import '../presentation/forecast_logic.dart';

Object? _normalizeJsonValue(Object? value) {
  if (value is Map) {
    return <String, dynamic>{
      for (final entry in value.entries)
        entry.key.toString(): _normalizeJsonValue(entry.value),
    };
  }

  if (value is List) {
    return value.map(_normalizeJsonValue).toList(growable: false);
  }

  return value;
}

Map<String, dynamic>? _toJsonMap(Object? value) {
  final normalized = _normalizeJsonValue(value);
  if (normalized is! Map<String, dynamic>) {
    return null;
  }
  return normalized;
}

Future<ForecastResponse?> _readForecastSnapshot(
  FirebaseDatabase database,
  String locationId,
) async {
  try {
    return await _readForecastSnapshotOnce(database, locationId);
  } catch (error) {
    if (_isPermissionDenied(error)) {
      if (kDebugMode) {
        debugPrint(
          'RTDB permission denied for location $locationId. '
          'Refreshing Firebase auth and retrying once.',
        );
      }
      final recovered = await _recoverAnonymousAuthSession();
      if (recovered) {
        try {
          return await _readForecastSnapshotOnce(database, locationId);
        } catch (retryError) {
          if (kDebugMode) {
            debugPrint(
              'Retry failed for RTDB forecast snapshot location '
              '$locationId: $retryError',
            );
          }
          return null;
        }
      }
    }

    if (kDebugMode) {
      debugPrint(
        'Unable to load RTDB forecast snapshot for location '
        '$locationId: $error',
      );
    }
    return null;
  }
}

Future<ForecastResponse?> _readForecastSnapshotOnce(
  FirebaseDatabase database,
  String locationId,
) async {
  final snapshot = await database
      .ref('public/v1/forecastByLocation/$locationId')
      .get();
  if (!snapshot.exists || snapshot.value == null) {
    return null;
  }

  final payload = _toJsonMap(snapshot.value);
  if (payload == null) {
    return null;
  }
  return ForecastResponse.fromJson(payload);
}

bool _isPermissionDenied(Object error) {
  if (error is FirebaseException) {
    final normalizedCode = error.code.toLowerCase();
    if (normalizedCode == 'permission-denied' ||
        normalizedCode == 'permission_denied' ||
        normalizedCode == 'database/permission-denied' ||
        normalizedCode == 'database/permission_denied') {
      return true;
    }
  }

  return error.toString().toLowerCase().contains('permission denied');
}

Future<bool> _recoverAnonymousAuthSession() async {
  final auth = FirebaseAuth.instance;
  var user = auth.currentUser;

  if (user != null && !user.isAnonymous) {
    await auth.signOut();
    user = null;
  }

  if (user == null) {
    try {
      await auth.signInAnonymously();
      return true;
    } catch (error) {
      if (kDebugMode) {
        debugPrint(
          'Anonymous sign-in failed while recovering RTDB auth: $error',
        );
      }
      return false;
    }
  }

  try {
    await user.getIdToken(true);
    return true;
  } on FirebaseAuthException {
    try {
      await auth.signOut();
      await auth.signInAnonymously();
      return true;
    } catch (error) {
      if (kDebugMode) {
        debugPrint(
          'Failed to recreate anonymous auth session for RTDB retry: $error',
        );
      }
      return false;
    }
  }
}

final forecastProvider = FutureProvider<ForecastResponse>((ref) async {
  final database = ref.watch(firebaseDatabaseProvider);
  final selectedLocation = ref.watch(selectedLocationProvider);
  final selected = await _readForecastSnapshot(database, selectedLocation.id);
  if (selected != null) {
    return selected;
  }

  if (selectedLocation.id != defaultLocationId) {
    final fallback = await _readForecastSnapshot(database, defaultLocationId);
    if (fallback != null) {
      return fallback;
    }
  }

  return ForecastResponse(
    generatedAt: DateTime.now().toUtc(),
    forecast: const <ForecastPoint>[],
  );
});

final chartDataProvider = Provider<List<ForecastChartPoint>>((ref) {
  final forecast = ref.watch(forecastProvider).value;
  final selectedLocation = ref.watch(selectedLocationProvider);

  if (forecast == null) {
    return const <ForecastChartPoint>[];
  }

  return buildChartData(forecast.forecast, selectedLocation.timeZoneId);
});

final warningDetailsProvider = Provider<List<WarningDetail>>((ref) {
  final chartData = ref.watch(chartDataProvider);
  final warnings = buildWarnings(chartData);
  return buildWarningDetails(warnings, chartData);
});

final bluebirdWindowsProvider = Provider<List<BluebirdWindow>>((ref) {
  final chartData = ref.watch(chartDataProvider);
  return buildBluebirdWindows(chartData);
});
