import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/forecast_point.dart';
import '../../locations/state/location_state.dart';
import '../presentation/forecast_logic.dart';

final forecastProvider = FutureProvider<ForecastResponse>((ref) async {
  final api = ref.watch(apiClientProvider);
  final selectedLocation = ref.watch(selectedLocationProvider);
  if (selectedLocation == null) {
    throw StateError('No location selected');
  }
  return api.getForecast(selectedLocation.id);
});

final chartDataProvider = Provider<List<ForecastChartPoint>>((ref) {
  final forecast = ref.watch(forecastProvider).valueOrNull;
  final selectedLocation = ref.watch(selectedLocationProvider);

  if (forecast == null || selectedLocation == null) {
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
