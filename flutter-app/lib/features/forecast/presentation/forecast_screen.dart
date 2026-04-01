import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../../../domain/forecast_location.dart';
import '../../../shared/app_colors.dart';
import '../../../shared/panel_card.dart';
import '../../locations/state/location_state.dart';
import '../state/forecast_state.dart';
import 'forecast_logic.dart';

class ForecastScreen extends ConsumerStatefulWidget {
  const ForecastScreen({super.key});

  @override
  ConsumerState<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends ConsumerState<ForecastScreen> {
  int? _activeIndex;

  void _openSettingsMenu(LocationsPayload payload) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Forecast settings',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              _LocationSelectors(
                payload: payload,
                onLocationSelected: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final locations = ref.watch(locationsProvider);
    final selectedLocation = ref.watch(selectedLocationProvider);
    final chartData = ref.watch(chartDataProvider);
    final warningDetails = ref.watch(warningDetailsProvider);
    final bluebirdWindows = ref.watch(bluebirdWindowsProvider);
    final forecastAsync = ref.watch(forecastProvider);

    final activeIndex = _activeIndex != null && _activeIndex! < chartData.length
        ? _activeIndex
        : null;
    final activePoint = activeIndex != null ? chartData[activeIndex] : null;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          selectedLocation.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Transform.translate(
                        offset: const Offset(4, -4),
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => _openSettingsMenu(locations),
                          child: const Text('Set Location'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Divider(color: Color.fromRGBO(255, 255, 255, 0.2)),
                  const SizedBox(height: 2),
                  _ForecastLegend(point: activePoint),
                  const SizedBox(height: 6),
                  if (forecastAsync.hasError)
                    Text(
                      forecastAsync.error.toString(),
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: AppColors.rain),
                    )
                  else if (forecastAsync.isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (chartData.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: Center(child: Text('Loading...')),
                    )
                  else
                    SizedBox(
                      height: 340,
                      child: _ForecastChart(
                        data: chartData,
                        activeIndex: activeIndex,
                        onPointSelected: (index) {
                          setState(() {
                            _activeIndex = index;
                          });
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _WarningsPanel(warnings: warningDetails),
                const SizedBox(height: 8),
                _BluebirdPanel(windows: bluebirdWindows),
                const SizedBox(height: 8),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationSelectors extends ConsumerWidget {
  const _LocationSelectors({required this.payload, this.onLocationSelected});

  final LocationsPayload payload;
  final VoidCallback? onLocationSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedLocation = ref.watch(selectedLocationProvider);
    final selectedState = payload.states
        .where((state) => state.id == selectedLocation.state)
        .first;
    final stateLocations = payload.locations
        .where((location) => location.state == selectedState.id)
        .toList(growable: false);
    final stateItems = payload.states
        .map(
          (state) => DropdownMenuItem<String>(
            value: state.id,
            child: Text(state.label),
          ),
        )
        .toList(growable: false);
    final locationItems = stateLocations
        .map(
          (location) => DropdownMenuItem<String>(
            value: location.id,
            child: Text(location.label),
          ),
        )
        .toList(growable: false);

    Widget stateSelector() {
      return DropdownButtonFormField<String>(
        initialValue: selectedState.id,
        decoration: const InputDecoration(labelText: 'State'),
        items: stateItems,
        onChanged: (value) {
          if (value == null) return;
          final nextLocation = payload.locations.firstWhere(
            (location) => location.state == value,
          );
          ref
              .read(selectedLocationControllerProvider.notifier)
              .setLocation(nextLocation.id);
        },
      );
    }

    Widget locationSelector() {
      return DropdownButtonFormField<String>(
        initialValue: selectedLocation.id,
        decoration: const InputDecoration(labelText: 'Location'),
        items: locationItems,
        onChanged: (value) {
          if (value == null) return;
          ref
              .read(selectedLocationControllerProvider.notifier)
              .setLocation(value);
          onLocationSelected?.call();
        },
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final isWide = constraints.maxWidth > 720;

        if (isWide) {
          return Row(
            children: <Widget>[
              Expanded(child: stateSelector()),
              const SizedBox(width: 12),
              Expanded(child: locationSelector()),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            stateSelector(),
            const SizedBox(height: 12),
            locationSelector(),
          ],
        );
      },
    );
  }
}

class _WarningsPanel extends StatelessWidget {
  const _WarningsPanel({required this.warnings});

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
                            ? Icons.cloudy_snowing
                            : Icons.air,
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

class _BluebirdPanel extends StatelessWidget {
  const _BluebirdPanel({required this.windows});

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

class _ForecastLegend extends StatelessWidget {
  const _ForecastLegend({required this.point});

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
          return point!.base.windMph == null
              ? placeholder
              : '${point!.base.windMph} mph';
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
            Icons.water_drop,
          )
        : _LegendMetric(
            'Snow',
            metricValue('snow'),
            AppColors.snowHighChance,
            Icons.ac_unit,
          );

    return Column(
      children: <Widget>[
        Text(
          point?.rangeLabel ?? 'Select a chart area to view details.',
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
                      Icons.ac_unit,
                    ),
                    _LegendMetric(
                      'Rain chance',
                      metricValue('rainChance'),
                      AppColors.rain,
                      Icons.umbrella,
                    ),
                    _LegendMetric(
                      'Temperature',
                      metricValue('temperature'),
                      AppColors.temperature,
                      Icons.thermostat,
                    ),
                    _LegendMetric(
                      'Wind',
                      metricValue('wind'),
                      AppColors.wind,
                      Icons.air,
                    ),
                    _LegendMetric(
                      'Cloud cover',
                      metricValue('cloud'),
                      AppColors.cloud,
                      Icons.cloud,
                    ),
                  ]
                  .map((metric) => _MetricView(metric: metric))
                  .toList(growable: false),
        ),
      ],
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

class _ForecastChart extends StatefulWidget {
  const _ForecastChart({
    required this.data,
    required this.onPointSelected,
    required this.activeIndex,
  });

  final List<ForecastChartPoint> data;
  final ValueChanged<int> onPointSelected;
  final int? activeIndex;

  @override
  State<_ForecastChart> createState() => _ForecastChartState();
}

class _ForecastChartState extends State<_ForecastChart> {
  static const double _chartAnimationDurationMs = 300;
  ChartSeriesController<ForecastChartPoint, DateTime>? _interactionController;

  void _handleChartTap(ChartTouchInteractionArgs args) {
    final controller = _interactionController;
    final data = widget.data;
    if (controller == null || data.isEmpty) {
      return;
    }

    final CartesianChartPoint<DateTime> point = controller.pixelToPoint(
      args.position,
    );
    final dynamic rawXValue = point.xValue;
    if (rawXValue is! num) {
      return;
    }

    final int nextIndex = rawXValue.round().clamp(0, data.length - 1).toInt();
    widget.onPointSelected(nextIndex);
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = widget.activeIndex;
    final selectedTime = selectedIndex != null
        ? widget.data[selectedIndex].chartTime
        : null;
    final selectedTimePlotBands = selectedTime == null
        ? const <PlotBand>[]
        : <PlotBand>[
            PlotBand(
              isVisible: true,
              start: selectedTime,
              end: selectedTime,
              shouldRenderAboveSeries: true,
              borderColor: AppColors.primary.withValues(alpha: 0.85),
              borderWidth: 2,
              dashArray: const <double>[6, 4],
            ),
          ];

    Color resolveSnowColor(ForecastChartPoint point) {
      const double lowChance = 10;
      const double highChance = 80;
      const double minOpacity = 0.4; // 60% transparent at 10% snow chance.
      const double maxOpacity = 1; // Solid white at 80%+ snow chance.

      final chance = (point.precipProbability ?? highChance)
          .clamp(0, 100)
          .toDouble();

      if (chance <= lowChance) {
        return AppColors.snowHighChance.withValues(alpha: minOpacity);
      }
      if (chance >= highChance) {
        return AppColors.snowHighChance.withValues(alpha: maxOpacity);
      }

      final normalized = (chance - lowChance) / (highChance - lowChance);
      final opacity = minOpacity + ((maxOpacity - minOpacity) * normalized);
      return AppColors.snowHighChance.withValues(alpha: opacity);
    }

    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      enableSideBySideSeriesPlacement: false,
      onChartTouchInteractionDown: _handleChartTap,
      primaryXAxis: DateTimeCategoryAxis(
        majorGridLines: const MajorGridLines(width: 0),
        majorTickLines: const MajorTickLines(size: 0, width: 0),
        axisLine: const AxisLine(color: Color.fromRGBO(203, 213, 245, 0.35)),
        labelStyle: const TextStyle(
          color: Color.fromRGBO(215, 227, 255, 1),
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
        interval: 1,
        axisLabelFormatter: (details) {
          final index = details.value.round();
          if (index < 0 || index >= widget.data.length) {
            return ChartAxisLabel('', details.textStyle);
          }

          final dayLabel = widget.data[index].dayLabel;
          final previousDayLabel = index > 0
              ? widget.data[index - 1].dayLabel
              : null;
          final showDayLabel = index == 0 || previousDayLabel != dayLabel;
          return ChartAxisLabel(
            showDayLabel ? dayLabel : '',
            details.textStyle,
          );
        },
        plotBands: selectedTimePlotBands,
      ),
      primaryYAxis: NumericAxis(isVisible: false),
      axes: const <ChartAxis>[
        NumericAxis(
          name: 'weatherAxis',
          isVisible: false,
          minimum: 0,
          maximum: 100,
        ),
      ],
      legend: const Legend(isVisible: false),
      tooltipBehavior: TooltipBehavior(enable: false),
      series: <CartesianSeries<ForecastChartPoint, DateTime>>[
        ColumnSeries<ForecastChartPoint, DateTime>(
          dataSource: widget.data,
          yAxisName: 'weatherAxis',
          xValueMapper: (point, _) => point.chartTime,
          yValueMapper: (point, _) => point.precipProbabilityChart ?? 0,
          animationDuration: _chartAnimationDurationMs,
          pointColorMapper: (_, pointIndex) => AppColors.rain,
          width: 0.7,
          borderRadius: BorderRadius.vertical(top: Radius.circular(5)),
          opacity: 0.8,
          onRendererCreated: (controller) {
            _interactionController = controller;
          },
          onPointTap: (details) {
            if (details.pointIndex != null) {
              widget.onPointSelected(details.pointIndex!);
            }
          },
        ),
        ColumnSeries<ForecastChartPoint, DateTime>(
          dataSource: widget.data,
          xValueMapper: (point, _) => point.chartTime,
          yValueMapper: (point, _) => point.snowChart,
          animationDuration: _chartAnimationDurationMs,
          width: 0.7,
          borderRadius: BorderRadius.vertical(top: Radius.circular(5)),
          pointColorMapper: (point, pointIndex) => resolveSnowColor(point),
          onPointTap: (details) {
            if (details.pointIndex != null) {
              widget.onPointSelected(details.pointIndex!);
            }
          },
        ),
        LineSeries<ForecastChartPoint, DateTime>(
          dataSource: widget.data,
          yAxisName: 'weatherAxis',
          xValueMapper: (point, _) => point.chartTime,
          yValueMapper: (point, _) => point.base.temperatureF ?? 0,
          animationDuration: _chartAnimationDurationMs,
          color: AppColors.temperature,
          width: 2,
          onPointTap: (details) {
            if (details.pointIndex != null) {
              widget.onPointSelected(details.pointIndex!);
            }
          },
        ),
        LineSeries<ForecastChartPoint, DateTime>(
          dataSource: widget.data,
          yAxisName: 'weatherAxis',
          xValueMapper: (point, _) => point.chartTime,
          yValueMapper: (point, _) => point.base.windMph ?? 0,
          animationDuration: _chartAnimationDurationMs,
          color: AppColors.wind,
          width: 2,
          onPointTap: (details) {
            if (details.pointIndex != null) {
              widget.onPointSelected(details.pointIndex!);
            }
          },
        ),
        LineSeries<ForecastChartPoint, DateTime>(
          dataSource: widget.data,
          yAxisName: 'weatherAxis',
          xValueMapper: (point, _) => point.chartTime,
          yValueMapper: (point, _) => (point.base.cloudCover ?? 0).toDouble(),
          animationDuration: _chartAnimationDurationMs,
          color: AppColors.cloud,
          width: 2,
          onPointTap: (details) {
            if (details.pointIndex != null) {
              widget.onPointSelected(details.pointIndex!);
            }
          },
        ),
      ],
    );
  }
}
