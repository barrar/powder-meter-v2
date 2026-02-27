import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/providers.dart';
import '../../../domain/forecast_location.dart';

const _selectedLocationPrefKey = 'selected_location_id';

final locationsProvider = FutureProvider<LocationsPayload>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.getLocations();
});

class SelectedLocationController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_selectedLocationPrefKey);
  }

  Future<void> setLocation(String locationId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectedLocationPrefKey, locationId);
    state = AsyncData(locationId);
  }
}

final selectedLocationControllerProvider =
    AsyncNotifierProvider<SelectedLocationController, String?>(SelectedLocationController.new);

final selectedLocationProvider = Provider<ForecastLocation?>((ref) {
  final locations = ref.watch(locationsProvider).valueOrNull?.locations;
  if (locations == null || locations.isEmpty) {
    return null;
  }

  final storedLocationId = ref.watch(selectedLocationControllerProvider).valueOrNull;
  if (storedLocationId == null) {
    return locations.first;
  }

  return locations.where((location) => location.id == storedLocationId).firstOrNull ?? locations.first;
});

final selectedStateProvider = Provider<ForecastStateOption?>((ref) {
  final payload = ref.watch(locationsProvider).valueOrNull;
  final selectedLocation = ref.watch(selectedLocationProvider);
  if (payload == null || selectedLocation == null) {
    return null;
  }
  return payload.states.where((state) => state.id == selectedLocation.state).firstOrNull;
});

final locationsForSelectedStateProvider = Provider<List<ForecastLocation>>((ref) {
  final payload = ref.watch(locationsProvider).valueOrNull;
  final selectedState = ref.watch(selectedStateProvider);

  if (payload == null || selectedState == null) {
    return const <ForecastLocation>[];
  }

  return payload.locations.where((location) => location.state == selectedState.id).toList(growable: false);
});
