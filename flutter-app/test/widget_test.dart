import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;

import 'package:powder_meter_flutter/features/forecast/presentation/forecast_logic.dart';
import 'package:powder_meter_flutter/domain/forecast_point.dart';

void main() {
  setUpAll(() {
    tz_data.initializeTimeZones();
  });

  test('buildChartData returns points with rain suppression behavior', () {
    final input = <ForecastPoint>[
      ForecastPoint(
        time: DateTime.parse('2026-02-10T12:00:00Z'),
        startTime: DateTime.parse('2026-02-10T12:00:00Z'),
        endTime: DateTime.parse('2026-02-10T18:00:00Z'),
        inches: 0,
        precipInches: 0.01,
        precipProbability: 10,
        temperatureF: 32,
        windMph: 5,
        windGustMph: 8,
        cloudCover: 60,
        precipitationType: 'rain',
        hasFreshPowder: false,
        isBluebird: false,
        alert: null,
      ),
    ];

    final chartData = buildChartData(input, 'America/Los_Angeles');

    expect(chartData, hasLength(1));
    expect(chartData.first.precipitationType, 'none');
    expect(chartData.first.precipProbabilityChart, isNull);
  });
}
