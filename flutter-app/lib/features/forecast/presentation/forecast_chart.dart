import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../../../shared/app_colors.dart';
import 'forecast_logic.dart';

class ForecastChart extends StatefulWidget {
  const ForecastChart({
    super.key,
    required this.data,
    required this.onPointSelected,
    required this.activeIndex,
  });

  final List<ForecastChartPoint> data;
  final ValueChanged<int> onPointSelected;
  final int? activeIndex;

  @override
  State<ForecastChart> createState() => _ForecastChartState();
}

class _ForecastChartState extends State<ForecastChart> {
  static const double _chartAnimationDurationMs = 300;
  static const double _barSeriesWidth = 0.7;
  static const BorderRadius _barSeriesBorderRadius = BorderRadius.vertical(
    top: Radius.circular(5),
  );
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

  void _handlePointTap(ChartPointDetails details) {
    final selectedIndex = details.pointIndex;
    if (selectedIndex == null) {
      return;
    }
    widget.onPointSelected(selectedIndex);
  }

  Color _resolveSnowColor(ForecastChartPoint point) {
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
              borderWidth: 3,
              dashArray: const <double>[6, 12],
            ),
          ];

    final chart = SfCartesianChart(
      plotAreaBorderWidth: 0,
      enableSideBySideSeriesPlacement: false,
      onChartTouchInteractionDown: _handleChartTap,
      primaryXAxis: DateTimeCategoryAxis(
        majorGridLines: const MajorGridLines(width: 0),
        majorTickLines: const MajorTickLines(size: 0, width: 0),
        axisLine: const AxisLine(color: Color.fromRGBO(203, 213, 245, 0.35)),
        labelStyle: const TextStyle(
          color: Color.fromRGBO(215, 227, 255, 1),
          fontWeight: kIsWeb ? FontWeight.w500 : FontWeight.w600,
          fontSize: kIsWeb ? 12 : 11,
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
          width: _barSeriesWidth,
          borderRadius: _barSeriesBorderRadius,
          opacity: 0.8,
          onRendererCreated: (controller) {
            _interactionController = controller;
          },
          onPointTap: _handlePointTap,
        ),
        ColumnSeries<ForecastChartPoint, DateTime>(
          dataSource: widget.data,
          xValueMapper: (point, _) => point.chartTime,
          yValueMapper: (point, _) => point.snowChart,
          animationDuration: _chartAnimationDurationMs,
          width: _barSeriesWidth,
          borderRadius: _barSeriesBorderRadius,
          pointColorMapper: (point, _) => _resolveSnowColor(point),
          onPointTap: _handlePointTap,
        ),
        SplineSeries<ForecastChartPoint, DateTime>(
          dataSource: widget.data,
          yAxisName: 'weatherAxis',
          xValueMapper: (point, _) => point.chartTime,
          yValueMapper: (point, _) => point.base.temperatureF ?? 0,
          animationDuration: _chartAnimationDurationMs,
          splineType: SplineType.monotonic,
          color: AppColors.temperature,
          width: 3,
          onPointTap: _handlePointTap,
        ),
        SplineSeries<ForecastChartPoint, DateTime>(
          dataSource: widget.data,
          yAxisName: 'weatherAxis',
          xValueMapper: (point, _) => point.chartTime,
          yValueMapper: (point, _) =>
              roundMphUp(point.base.windGustMph ?? point.base.windMph) ?? 0,
          animationDuration: _chartAnimationDurationMs,
          splineType: SplineType.monotonic,
          color: AppColors.wind,
          width: 3,
          onPointTap: _handlePointTap,
        ),
        SplineSeries<ForecastChartPoint, DateTime>(
          dataSource: widget.data,
          yAxisName: 'weatherAxis',
          xValueMapper: (point, _) => point.chartTime,
          yValueMapper: (point, _) => (point.base.cloudCover ?? 0).toDouble(),
          animationDuration: _chartAnimationDurationMs,
          splineType: SplineType.monotonic,
          color: AppColors.cloud,
          width: 3,
          onPointTap: _handlePointTap,
        ),
      ],
    );

    if (!kIsWeb || MediaQuery.devicePixelRatioOf(context) >= 1.5) {
      return chart;
    }

    // Supersample only the plot on low-density displays. The outer filter
    // averages each 2x2 block without changing layout or pointer coordinates.
    return Transform.scale(
      scale: 0.5,
      filterQuality: FilterQuality.low,
      child: Transform.scale(scale: 2, child: chart),
    );
  }
}
