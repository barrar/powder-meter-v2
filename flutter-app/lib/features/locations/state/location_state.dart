import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/static_locations.dart';
import '../../../domain/forecast_location.dart';

const _selectedLocationPrefKey = 'selected_location_id';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope.',
  );
});

final locationsProvider = Provider<LocationsPayload>((ref) {
  return staticLocationsPayload;
});

class SelectedLocationController extends Notifier<String> {
  @override
  String build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final payload = ref.watch(locationsProvider);
    final storedLocationId = prefs.getString(_selectedLocationPrefKey);
    final locationIds = payload.locations
        .map((location) => location.id)
        .toSet();
    if (storedLocationId != null && locationIds.contains(storedLocationId)) {
      return storedLocationId;
    }

    return defaultLocationId;
  }

  Future<void> setLocation(String locationId) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_selectedLocationPrefKey, locationId);
    state = locationId;
  }
}

final selectedLocationControllerProvider =
    NotifierProvider<SelectedLocationController, String>(
      SelectedLocationController.new,
    );

final selectedLocationProvider = Provider<ForecastLocation>((ref) {
  final locations = ref.watch(locationsProvider).locations;
  final storedLocationId = ref.watch(selectedLocationControllerProvider);
  return locations
          .where((location) => location.id == storedLocationId)
          .firstOrNull ??
      locations.first;
});

final selectedStateProvider = Provider<ForecastStateOption>((ref) {
  final payload = ref.watch(locationsProvider);
  final selectedLocation = ref.watch(selectedLocationProvider);
  return payload.states
          .where((state) => state.id == selectedLocation.state)
          .firstOrNull ??
      payload.states.first;
});

final locationsForSelectedStateProvider = Provider<List<ForecastLocation>>((
  ref,
) {
  final payload = ref.watch(locationsProvider);
  final selectedState = ref.watch(selectedStateProvider);

  return payload.locations
      .where((location) => location.state == selectedState.id)
      .toList(growable: false);
});
