import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/forecast_location.dart';
import '../../../shared/app_colors.dart';
import '../../../shared/panel_card.dart';
import '../../locations/state/location_state.dart';
import '../state/forecast_state.dart';
import 'forecast_chart.dart';
import 'forecast_panels.dart';
import 'web_links_stub.dart' if (dart.library.js_interop) 'web_links.dart';

const _wideLayoutWidth = 720.0;
const _forecastLoadErrorMessage =
    'Unable to load forecast right now. Please try again in a moment.';

class ForecastScreen extends ConsumerStatefulWidget {
  const ForecastScreen({super.key});

  @override
  ConsumerState<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends ConsumerState<ForecastScreen> {
  static const double _chartHeight = 340;
  final ValueNotifier<int?> _activeIndexNotifier = ValueNotifier<int?>(null);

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
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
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
  void dispose() {
    _activeIndexNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locations = ref.watch(locationsProvider);
    final selectedLocation = ref.watch(selectedLocationProvider);
    if (kIsWeb) {
      ref.listen(selectedLocationProvider, (_, _) {
        _activeIndexNotifier.value = null;
      });
    }
    final chartData = ref.watch(chartDataProvider);
    final warningDetails = ref.watch(warningDetailsProvider);
    final bluebirdWindows = ref.watch(bluebirdWindowsProvider);
    final forecastAsync = ref.watch(forecastProvider);

    return SafeArea(
      bottom: false,
      child: _ForecastScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (kIsWeb)
                    _LocationSelectors(payload: locations)
                  else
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
                  ValueListenableBuilder<int?>(
                    valueListenable: _activeIndexNotifier,
                    builder: (context, selectedIndex, child) {
                      final activeIndex =
                          selectedIndex != null &&
                              selectedIndex < chartData.length
                          ? selectedIndex
                          : null;
                      final activePoint = activeIndex != null
                          ? chartData[activeIndex]
                          : null;

                      return Column(
                        children: <Widget>[
                          ForecastLegend(point: activePoint),
                          const SizedBox(height: 6),
                          if (forecastAsync.hasError)
                            Text(
                              _forecastLoadErrorMessage,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.rain),
                            )
                          else if (forecastAsync.isLoading)
                            const SizedBox(
                              height: _chartHeight,
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (chartData.isEmpty)
                            const SizedBox(
                              height: _chartHeight,
                              child: Center(child: Text('Loading...')),
                            )
                          else
                            SizedBox(
                              height: _chartHeight,
                              child: ForecastChart(
                                data: chartData,
                                activeIndex: activeIndex,
                                onPointSelected: (index) {
                                  _activeIndexNotifier.value = index;
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final warnings = WarningsPanel(warnings: warningDetails);
                final bluebird = BluebirdPanel(windows: bluebirdWindows);
                if (kIsWeb && constraints.maxWidth > _wideLayoutWidth) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: warnings),
                      const SizedBox(width: 8),
                      Expanded(child: bluebird),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [warnings, const SizedBox(height: 8), bluebird],
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ForecastScrollView extends StatelessWidget {
  const _ForecastScrollView({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.fromLTRB(4, 4, 4, 16);
    if (!kIsWeb) {
      return SingleChildScrollView(padding: padding, child: child);
    }

    // Keep the footer at the bottom of short pages and in the scroll flow on long ones.
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(padding: padding, child: child),
        ),
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ForecastFooter(),
          ),
        ),
      ],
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
            child: Text(location.label, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList(growable: false);

    Widget stateSelector() {
      return DropdownButtonFormField<String>(
        isExpanded: kIsWeb,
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
        isExpanded: kIsWeb,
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
        final isWide = constraints.maxWidth > _wideLayoutWidth;

        if (isWide) {
          return Row(
            children: <Widget>[
              Expanded(child: stateSelector()),
              const SizedBox(width: 12),
              Expanded(child: locationSelector()),
              if (kIsWeb) ...[const SizedBox(width: 16), const StoreBadges()],
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            stateSelector(),
            const SizedBox(height: 12),
            locationSelector(),
            if (kIsWeb) const Center(child: StoreBadges()),
          ],
        );
      },
    );
  }
}
