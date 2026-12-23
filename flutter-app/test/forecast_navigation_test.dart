import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:powder_meter_flutter/app/app.dart';
import 'package:powder_meter_flutter/app/route_paths.dart';
import 'package:powder_meter_flutter/app/router.dart';
import 'package:powder_meter_flutter/data/providers.dart';
import 'package:powder_meter_flutter/domain/forecast_point.dart';
import 'package:powder_meter_flutter/features/forecast/presentation/forecast_chart.dart';
import 'package:powder_meter_flutter/features/forecast/presentation/forecast_logic.dart';
import 'package:powder_meter_flutter/features/forecast/presentation/forecast_panels.dart';
import 'package:powder_meter_flutter/features/forecast/state/forecast_state.dart';
import 'package:powder_meter_flutter/features/locations/state/location_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;

class _FakeAnalytics extends Fake implements FirebaseAnalytics {
  @override
  Future<void> logScreenView({
    String? screenClass,
    String? screenName,
    Map<String, Object>? parameters,
    AnalyticsCallOptions? callOptions,
  }) async {}
}

ForecastResponse _forecast() {
  final start = DateTime.utc(2026, 1, 1, 12);
  return ForecastResponse(
    generatedAt: start,
    forecast: [
      for (final hour in [0, 6])
        ForecastPoint.fromJson({
          'time': start.add(Duration(hours: hour)).toIso8601String(),
          'startTime': start.add(Duration(hours: hour)).toIso8601String(),
          'endTime': start.add(Duration(hours: hour + 6)).toIso8601String(),
          'precipitationType': 'none',
          'windMph': hour == 0 ? 40 : 5,
          'isBluebird': hour == 6,
        }),
    ],
  );
}

void main() {
  setUpAll(tz_data.initializeTimeZones);
  for (final density in [1.0, 2.0]) {
    testWidgets('chart taps select the right period at ${density}x', (
      tester,
    ) async {
      final data = buildChartData(_forecast().forecast, 'America/Los_Angeles');
      int? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(devicePixelRatio: density),
              child: SizedBox(
                height: 340,
                child: ForecastChart(
                  data: data,
                  activeIndex: null,
                  onPointSelected: (index) => selected = index,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final rect = tester.getRect(find.byType(ForecastChart));
      for (final index in [0, 1]) {
        await tester.tapAt(
          Offset(rect.left + rect.width * (index + 0.5) / 2, rect.center.dy),
        );
        await tester.pumpAndSettle();
        expect(selected, index);
      }
    });
  }

  testWidgets('forecasts are shared but alert navigation is native only', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer.test(
      overrides: [
        firebaseAnalyticsProvider.overrideWithValue(_FakeAnalytics()),
        sharedPreferencesProvider.overrideWithValue(preferences),
        forecastProvider.overrideWithValue(AsyncData(_forecast())),
      ],
    );
    final router = container.read(appRouterProvider);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PowderMeterApp(),
      ),
    );
    await tester.pumpAndSettle();

    final selectors = find.byType(DropdownButtonFormField<String>);
    final storeLink = find.bySemanticsLabel('Get it on Google Play');
    final appStore = find.bySemanticsLabel('Coming soon to App Store');
    expect(find.text('Set Location'), kIsWeb ? findsNothing : findsOneWidget);
    expect(selectors, kIsWeb ? findsNWidgets(2) : findsNothing);
    expect(storeLink, kIsWeb ? findsOneWidget : findsNothing);
    expect(appStore, kIsWeb ? findsOneWidget : findsNothing);
    if (kIsWeb) {
      expect(find.text('Coming soon to'), findsOneWidget);
      expect(find.text('App Store'), findsOneWidget);
      final google = tester.getSemantics(storeLink).getSemanticsData();
      expect(
        google.linkUrl.toString(),
        'https://play.google.com/store/apps/details?id=com.nobrakes.android.powdermeter',
      );
      expect(google.hasAction(SemanticsAction.tap), isTrue);
      final apple = tester.getSemantics(appStore).getSemanticsData();
      expect(apple.linkUrl, isNull);
      expect(apple.hasAction(SemanticsAction.tap), isFalse);
    }
    expect(find.byType(ForecastChart), findsOneWidget);
    expect(find.text('Warnings'), findsOneWidget);
    expect(find.text('Wind 40 mph'), findsOneWidget);
    expect(find.text('Bluebird windows'), findsOneWidget);
    expect(find.text('Thursday, Jan 1, 10am'), findsOneWidget);
    expect(find.byType(NavigationBar), kIsWeb ? findsNothing : findsOneWidget);
    expect(find.text('Alerts'), kIsWeb ? findsNothing : findsOneWidget);
    expect(find.text('Inbox'), kIsWeb ? findsNothing : findsOneWidget);

    for (final path in [
      AppRoutePaths.alertSettings,
      AppRoutePaths.alertInbox,
    ]) {
      expect(router.configuration.findMatch(Uri.parse(path)).isError, kIsWeb);
      if (kIsWeb) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, AppRoutePaths.forecast);
        expect(selectors, findsNWidgets(2));
      }
    }

    final warnings = find.byType(WarningsPanel);
    final bluebird = find.byType(BluebirdPanel);
    final copyright = find.text('© 2026 Jeremiah Barrar');
    final source = find.text('Source code on GitHub');
    if (kIsWeb) {
      await tester.binding.setSurfaceSize(const Size(1200, 1050));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpAndSettle();
    }
    expect(copyright, kIsWeb ? findsOneWidget : findsNothing);
    expect(source, kIsWeb ? findsOneWidget : findsNothing);

    if (kIsWeb) {
      expect(find.text('Powder Meter'), findsOneWidget);
      expect(tester.getTopLeft(warnings).dy, tester.getTopLeft(bluebird).dy);
      expect(tester.getSize(warnings).width, tester.getSize(bluebird).width);
      expect(
        tester.getTopRight(warnings).dx,
        lessThan(tester.getTopLeft(bluebird).dx),
      );
      final github = tester
          .getSemantics(find.bySemanticsLabel('Source code on GitHub'))
          .getSemanticsData();
      expect(
        github.linkUrl.toString(),
        'https://github.com/barrar/powder-meter-v2',
      );
      expect(github.hasAction(SemanticsAction.tap), isTrue);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(copyright).dy,
        greaterThan(tester.getBottomLeft(bluebird).dy),
      );
      await tester.ensureVisible(selectors.first);
      await tester.pumpAndSettle();
    }
    expect(
      tester.getTopLeft(bluebird).dy,
      greaterThan(tester.getBottomLeft(warnings).dy),
    );

    if (kIsWeb) {
      await tester.tap(selectors.first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Utah').last);
      await tester.pumpAndSettle();
      expect(container.read(selectedLocationProvider).state, 'utah');

      await tester.tap(selectors.last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Snowbird').last);
      await tester.pumpAndSettle();
      expect(container.read(selectedLocationProvider).id, 'snowbird');
      expect(selectors, findsNWidgets(2));
      expect(find.text('Forecast settings'), findsNothing);
    } else {
      await tester.tap(find.text('Set Location'));
      await tester.pumpAndSettle();
      expect(find.text('Forecast settings'), findsOneWidget);
      expect(selectors, findsNWidgets(2));
      expect(storeLink, findsNothing);
    }
  });
}
