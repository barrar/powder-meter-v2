import 'package:collection/collection.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../domain/forecast_point.dart';

const double _rainWarningThreshold = 10;
const double _rainPrecipThreshold = 0.02;
const double _windWarningThreshold = 20;
const double _windGustDisplayThresholdMph = 5;
const int _maxWarningRangeMs = 24 * 60 * 60 * 1000;

class ForecastChartPoint {
  const ForecastChartPoint({
    required this.base,
    required this.index,
    required this.chartTime,
    required this.timeLabel,
    required this.dateLabel,
    required this.rangeLabel,
    required this.dayLabel,
    required this.endTimeLabel,
    required this.endTimeMs,
    required this.snowChart,
    required this.precipProbabilityChart,
    required this.showRainRisk,
    required this.showWindRisk,
    required this.peakWindMph,
    required this.precipInches,
    required this.precipProbability,
    required this.precipitationType,
  });

  final ForecastPoint base;
  final int index;
  final DateTime chartTime;
  final String timeLabel;
  final String dateLabel;
  final String rangeLabel;
  final String dayLabel;
  final String endTimeLabel;
  final int endTimeMs;
  final double snowChart;
  final double? precipProbabilityChart;
  final bool showRainRisk;
  final bool showWindRisk;
  final double? peakWindMph;
  final double? precipInches;
  final double? precipProbability;
  final String precipitationType;
}

class WarningRange {
  const WarningRange({
    required this.alert,
    required this.startIndex,
    required this.endIndex,
    required this.startLabel,
    required this.endLabel,
    required this.startDateLabel,
    required this.startTimeMs,
    required this.endTimeMs,
  });

  final String alert;
  final int startIndex;
  final int endIndex;
  final String startLabel;
  final String endLabel;
  final String startDateLabel;
  final int startTimeMs;
  final int endTimeMs;
}

class WarningDetail {
  const WarningDetail({
    required this.id,
    required this.alert,
    required this.rangeLabel,
    required this.summaryText,
  });

  final String id;
  final String alert;
  final String rangeLabel;
  final String summaryText;
}

class BluebirdWindow {
  const BluebirdWindow({required this.key, required this.label});

  final String key;
  final String label;
}

String _normalizeTimeLabel(String value) =>
    value.replaceAll(RegExp(r'\s+'), '').toLowerCase();

int? roundMphUp(double? value) => value?.ceil();

double? resolveDisplayWindGustMph({
  required double? windMph,
  required double? windGustMph,
}) {
  if (windMph == null || windGustMph == null) {
    return null;
  }
  if (windGustMph - windMph < _windGustDisplayThresholdMph) {
    return null;
  }
  return windGustMph;
}

String formatWindRangeMph({
  required double? windMph,
  required double? windGustMph,
}) {
  final roundedWind = roundMphUp(windMph);
  if (roundedWind == null) {
    return '-';
  }

  final qualifyingGust = resolveDisplayWindGustMph(
    windMph: windMph,
    windGustMph: windGustMph,
  );
  final roundedGust = roundMphUp(qualifyingGust);
  if (roundedGust == null) {
    return '$roundedWind mph';
  }
  return '$roundedWind-$roundedGust mph';
}

tz.TZDateTime _toTzDate(DateTime value, String timezone) {
  final location = tz.getLocation(timezone);
  return tz.TZDateTime.from(value.toUtc(), location);
}

List<ForecastChartPoint> buildChartData(
  List<ForecastPoint> points,
  String timezone,
) {
  final dateFormat = DateFormat('EEEE, MMM d');
  final dayFormat = DateFormat('EEE');
  final hourFormat = DateFormat('h a');

  return points
      .mapIndexed((index, point) {
        final current = _toTzDate(point.time, timezone);
        // Syncfusion DateTimeCategoryAxis requires runtimeType DateTime (not TZDateTime).
        // Use a plain DateTime with the selected-location wall-clock fields so
        // axis labels stay aligned to the same local-day boundaries as the panel.
        final chartTime = DateTime(
          current.year,
          current.month,
          current.day,
          current.hour,
          current.minute,
          current.second,
          current.millisecond,
          current.microsecond,
        );
        final currentTimeMs = point.time.millisecondsSinceEpoch;

        final next = index + 1 < points.length
            ? _toTzDate(points[index + 1].time, timezone)
            : null;
        final nextTimeMs =
            next?.millisecondsSinceEpoch ??
            (index > 0
                ? currentTimeMs +
                      (currentTimeMs -
                          points[index - 1].time.millisecondsSinceEpoch)
                : currentTimeMs);

        final timeOnly = _normalizeTimeLabel(hourFormat.format(current));
        final dateLabel = dateFormat.format(current);
        final timeLabel = '$dateLabel, $timeOnly';
        final endTimeLabel = next != null
            ? '${dateFormat.format(next)}, ${_normalizeTimeLabel(hourFormat.format(next))}'
            : timeLabel;
        final rangeLabel = next != null
            ? '$timeLabel - ${_normalizeTimeLabel(hourFormat.format(next))}'
            : timeLabel;
        final dayLabel = dayFormat.format(current);

        final isRain = point.precipitationType == 'rain';
        final probabilityValue = point.precipProbability;
        final rainAmount = point.precipInches ?? 0.0;
        final rainChance = probabilityValue ?? 0.0;
        final suppressRain = isRain && (rainChance < 20 || rainAmount <= 0.02);

        final double adjustedPrecipInches = suppressRain ? 0.0 : rainAmount;
        final double? adjustedProbability = suppressRain
            ? 0.0
            : probabilityValue;
        final adjustedPrecipType = suppressRain
            ? 'none'
            : point.precipitationType;

        final hasMeaningfulPrecip = adjustedPrecipInches > _rainPrecipThreshold;
        final hasRainProbability = adjustedProbability == null
            ? _rainWarningThreshold <= 0
            : adjustedProbability >= _rainWarningThreshold;
        final showRainRisk =
            isRain && hasMeaningfulPrecip && hasRainProbability;
        final chartProbability = showRainRisk ? adjustedProbability : null;

        final peakWind =
            resolveDisplayWindGustMph(
              windMph: point.windMph,
              windGustMph: point.windGustMph,
            ) ??
            point.windMph;
        final showWindRisk =
            peakWind != null && peakWind > _windWarningThreshold;

        return ForecastChartPoint(
          base: point,
          index: index,
          chartTime: chartTime,
          timeLabel: timeLabel,
          dateLabel: dateLabel,
          rangeLabel: rangeLabel,
          dayLabel: dayLabel,
          endTimeLabel: endTimeLabel,
          endTimeMs: nextTimeMs,
          snowChart: point.inches ?? 0.0,
          precipProbabilityChart: chartProbability,
          showRainRisk: showRainRisk,
          showWindRisk: showWindRisk,
          peakWindMph: peakWind,
          precipInches: adjustedPrecipInches == 0 ? null : adjustedPrecipInches,
          precipProbability: adjustedProbability,
          precipitationType: adjustedPrecipType,
        );
      })
      .toList(growable: false);
}

bool _isRainWarningPoint(ForecastChartPoint point) =>
    point.showRainRisk || point.base.alert == 'rain';

bool _isWindWarningPoint(ForecastChartPoint point) => point.showWindRisk;

List<WarningRange> _buildWarningSegments(
  List<ForecastChartPoint> chartData,
  String alert,
  bool Function(ForecastChartPoint point) shouldInclude,
) {
  final segments = <WarningRange>[];
  WarningRange? current;

  for (var index = 0; index < chartData.length; index += 1) {
    final point = chartData[index];

    if (!shouldInclude(point)) {
      current = null;
      continue;
    }

    final pointTimeMs = point.base.time.millisecondsSinceEpoch;

    if (current == null) {
      current = WarningRange(
        alert: alert,
        startIndex: index,
        endIndex: index,
        startLabel: point.timeLabel,
        endLabel: point.endTimeLabel,
        startDateLabel: point.dateLabel,
        startTimeMs: pointTimeMs,
        endTimeMs: point.endTimeMs,
      );
      segments.add(current);
      continue;
    }

    final exceedsWindow =
        point.endTimeMs - current.startTimeMs > _maxWarningRangeMs;
    if (exceedsWindow) {
      current = WarningRange(
        alert: alert,
        startIndex: index,
        endIndex: index,
        startLabel: point.timeLabel,
        endLabel: point.endTimeLabel,
        startDateLabel: point.dateLabel,
        startTimeMs: pointTimeMs,
        endTimeMs: point.endTimeMs,
      );
      segments.add(current);
      continue;
    }

    current = WarningRange(
      alert: current.alert,
      startIndex: current.startIndex,
      endIndex: index,
      startLabel: current.startLabel,
      endLabel: point.endTimeLabel,
      startDateLabel: current.startDateLabel,
      startTimeMs: current.startTimeMs,
      endTimeMs: point.endTimeMs,
    );
    segments[segments.length - 1] = current;
  }

  return segments;
}

List<WarningRange> _mergeWarningSegments(List<WarningRange> segments) {
  final merged = <WarningRange>[];

  for (final segment in segments) {
    final current = merged.isNotEmpty ? merged.last : null;
    if (current == null) {
      merged.add(segment);
      continue;
    }

    final withinWindow =
        segment.endTimeMs - current.startTimeMs <= _maxWarningRangeMs;
    if (withinWindow) {
      merged[merged.length - 1] = WarningRange(
        alert: current.alert,
        startIndex: current.startIndex,
        endIndex: segment.endIndex,
        startLabel: current.startLabel,
        endLabel: segment.endLabel,
        startDateLabel: current.startDateLabel,
        startTimeMs: current.startTimeMs,
        endTimeMs: segment.endTimeMs,
      );
    } else {
      merged.add(segment);
    }
  }

  return merged;
}

List<WarningRange> buildWarnings(List<ForecastChartPoint> chartData) {
  final rain = _mergeWarningSegments(
    _buildWarningSegments(chartData, 'rain', _isRainWarningPoint),
  );
  final wind = _mergeWarningSegments(
    _buildWarningSegments(chartData, 'wind', _isWindWarningPoint),
  );

  return <WarningRange>[...rain, ...wind]
    ..sort((a, b) => a.startIndex.compareTo(b.startIndex));
}

String _formatPercent(double? value) {
  if (value == null) return '-';
  return '${value.round()}%';
}

String _formatInches(double? value) {
  if (value == null) return '-';
  return '${(value * 100).round() / 100}"';
}

List<WarningDetail> buildWarningDetails(
  List<WarningRange> warnings,
  List<ForecastChartPoint> chartData,
) {
  final details = <WarningDetail>[];

  for (final warning in warnings) {
    final rangeLabel = '${warning.startLabel} - ${warning.endLabel}';

    if (warning.alert == 'rain') {
      final points = chartData
          .sublist(warning.startIndex, warning.endIndex + 1)
          .where(_isRainWarningPoint)
          .toList();
      if (points.isEmpty) {
        continue;
      }

      final chanceValues = points
          .map((point) => point.precipProbability)
          .whereType<double>()
          .toList(growable: false);
      final averageChance = chanceValues.isEmpty
          ? null
          : chanceValues.reduce((a, b) => a + b) / chanceValues.length;
      final totalPrecip = points.fold<double>(
        0,
        (sum, point) => sum + (point.precipInches ?? 0),
      );
      if (totalPrecip < 0.04) {
        continue;
      }

      details.add(
        WarningDetail(
          id: 'rain-${warning.startIndex}-${warning.endIndex}',
          alert: 'rain',
          rangeLabel: rangeLabel,
          summaryText:
              'Average rain chance ${_formatPercent(averageChance)}, total rain ${_formatInches(totalPrecip)}',
        ),
      );
      continue;
    }

    final points = chartData
        .sublist(warning.startIndex, warning.endIndex + 1)
        .where(_isWindWarningPoint)
        .toList();
    final windValues = points
        .map((point) => point.base.windMph)
        .whereType<double>()
        .toList(growable: false);
    final averageWind = windValues.isEmpty
        ? null
        : windValues.reduce((a, b) => a + b) / windValues.length;
    final peakWindGust = points
        .map(
          (point) => resolveDisplayWindGustMph(
            windMph: point.base.windMph,
            windGustMph: point.base.windGustMph,
          ),
        )
        .whereType<double>()
        .fold<double?>(null, (acc, next) {
          if (acc == null) return next;
          return next > acc ? next : acc;
        });

    details.add(
      WarningDetail(
        id: 'wind-${warning.startIndex}-${warning.endIndex}',
        alert: 'wind',
        rangeLabel: rangeLabel,
        summaryText:
            'Wind ${formatWindRangeMph(windMph: averageWind, windGustMph: peakWindGust)}',
      ),
    );
  }

  return details;
}

List<BluebirdWindow> buildBluebirdWindows(List<ForecastChartPoint> chartData) {
  return chartData
      .where((point) => point.base.isBluebird)
      .map(
        (point) => BluebirdWindow(
          key: point.base.startTime.toIso8601String(),
          label: point.timeLabel,
        ),
      )
      .toList(growable: false);
}
