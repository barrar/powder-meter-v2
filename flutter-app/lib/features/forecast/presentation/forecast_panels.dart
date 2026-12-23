import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/panel_card.dart';
import 'forecast_logic.dart';

class ForecastLegend extends StatelessWidget {
  const ForecastLegend({super.key, required this.point});

  final ForecastChartPoint? point;

  @override
  Widget build(BuildContext context) {
    const String placeholder = '-';

    String metricValue(String type) {
      if (point == null) return placeholder;

      switch (type) {
        case 'snow':
          return '${point!.base.inches ?? 0}"';
        case 'rain':
          return '${point!.precipInches ?? 0}"';
        case 'snowChance':
          if (point!.precipitationType == 'snow') {
            return '${point!.precipProbability?.round() ?? 0}%';
          }
          if (point!.precipitationType == 'none') return '0%';
          return placeholder;
        case 'rainChance':
          if (point!.precipitationType == 'rain') {
            return '${point!.precipProbability?.round() ?? 0}%';
          }
          if (point!.precipitationType == 'none') return '0%';
          return placeholder;
        case 'temperature':
          return point!.base.temperatureF == null
              ? placeholder
              : '${point!.base.temperatureF!.round()}°F';
        case 'wind':
          return formatWindRangeMph(
            windMph: point!.base.windMph,
            windGustMph: point!.base.windGustMph,
          );
        case 'cloud':
          return point!.base.cloudCover == null
              ? placeholder
              : '${point!.base.cloudCover}%';
        default:
          return placeholder;
      }
    }

    final bool showRainAmount = point?.precipitationType == 'rain';
    final _LegendMetric precipAmountMetric = showRainAmount
        ? _LegendMetric(
            'Rain',
            metricValue('rain'),
            AppColors.rain,
            CupertinoIcons.drop_fill,
          )
        : _LegendMetric(
            'Snow',
            metricValue('snow'),
            AppColors.snowHighChance,
            CupertinoIcons.snow,
          );

    return Column(
      children: <Widget>[
        Text(
          point?.rangeLabel ?? 'Select a chart area to view details',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        const Divider(color: Color.fromRGBO(255, 255, 255, 0.2)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 14,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children:
              <_LegendMetric>[
                    precipAmountMetric,
                    _LegendMetric(
                      'Snow chance',
                      metricValue('snowChance'),
                      AppColors.snowHighChance,
                      CupertinoIcons.cloud_snow_fill,
                    ),
                    _LegendMetric(
                      'Rain chance',
                      metricValue('rainChance'),
                      AppColors.rain,
                      CupertinoIcons.cloud_rain_fill,
                    ),
                    _LegendMetric(
                      'Temperature',
                      metricValue('temperature'),
                      AppColors.temperature,
                      CupertinoIcons.thermometer,
                    ),
                    _LegendMetric(
                      'Wind',
                      metricValue('wind'),
                      AppColors.wind,
                      CupertinoIcons.wind,
                    ),
                    _LegendMetric(
                      'Cloud cover',
                      metricValue('cloud'),
                      AppColors.cloud,
                      CupertinoIcons.cloud_fill,
                    ),
                  ]
                  .map((metric) => _MetricView(metric: metric))
                  .toList(growable: false),
        ),
      ],
    );
  }
}

class WarningsPanel extends StatelessWidget {
  const WarningsPanel({super.key, required this.warnings});

  final List<WarningDetail> warnings;

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Warnings',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          if (warnings.isEmpty)
            Text(
              'No active warnings.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            )
          else
            Column(
              children: warnings
                  .map(
                    (warning) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        warning.alert == 'rain'
                            ? CupertinoIcons.cloud_rain_fill
                            : CupertinoIcons.wind,
                        color: warning.alert == 'rain'
                            ? AppColors.rain
                            : AppColors.wind,
                      ),
                      title: Text(
                        warning.rangeLabel,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        warning.summaryText,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
        ],
      ),
    );
  }
}

class BluebirdPanel extends StatelessWidget {
  const BluebirdPanel({super.key, required this.windows});

  final List<BluebirdWindow> windows;

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Bluebird windows',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          if (windows.isEmpty)
            Text(
              'No bluebird windows in this range yet.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: windows
                  .map(
                    (window) => Chip(
                      label: Text(window.label),
                      side: const BorderSide(color: AppColors.primary),
                    ),
                  )
                  .toList(growable: false),
            ),
        ],
      ),
    );
  }
}

class _LegendMetric {
  const _LegendMetric(this.label, this.value, this.color, this.icon);

  final String label;
  final String value;
  final Color color;
  final IconData icon;
}

class _MetricView extends StatelessWidget {
  const _MetricView({required this.metric});

  final _LegendMetric metric;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      child: Column(
        children: <Widget>[
          Icon(metric.icon, color: metric.color, size: 18),
          const SizedBox(height: 4),
          Text(
            metric.label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: metric.color,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            metric.value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: metric.color,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
