import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;

import 'app/app.dart';
import 'app/route_paths.dart';
import 'app/router.dart';
import 'data/providers.dart';
import 'features/alerts/state/inbox_state.dart';
import 'features/forecast/state/forecast_state.dart';
import 'features/locations/state/location_state.dart';
import 'services/firebase_bootstrap.dart';
import 'services/notification_service.dart';

// Flutter web bundles only Roboto Regular by default.
Future<void> _loadWebFonts() async {
  try {
    final roboto = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/Roboto-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    await roboto.load();
  } catch (error) {
    debugPrint('Using the default web font: $error');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  tz_data.initializeTimeZones();
  final prefsFuture = SharedPreferences.getInstance();
  final startup = Future.wait([
    initializeFirebase(),
    if (kIsWeb) _loadWebFonts(),
  ]);
  final prefs = await prefsFuture;
  await startup;

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const _Bootstrap(),
    ),
  );
}

class _Bootstrap extends ConsumerStatefulWidget {
  const _Bootstrap();

  @override
  ConsumerState<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends ConsumerState<_Bootstrap>
    with WidgetsBindingObserver {
  static const _forecastRefreshInterval = Duration(hours: 1);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_performStartupTasks());
  }

  Future<void> _performStartupTasks() async {
    if (!kIsWeb) {
      await _initNotifications();
      if (!mounted) {
        return;
      }
    }
    // Prime forecast data once at app startup to reduce first-view latency.
    ref.read(forecastProvider.future);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      return;
    }
    _refreshForegroundData();
  }

  void _refreshForegroundData() {
    if (!kIsWeb) {
      ref.invalidate(inboxProvider);
    }

    if (_shouldRefreshForecast()) {
      ref.invalidate(forecastProvider);
    }
  }

  bool _shouldRefreshForecast() {
    final forecastAsync = ref.read(forecastProvider);
    if (forecastAsync.isLoading) {
      return false;
    }

    final forecast = forecastAsync.asData?.value;
    if (forecast == null || forecast.forecast.isEmpty) {
      return true;
    }

    final forecastAge = DateTime.now().toUtc().difference(
      forecast.generatedAt.toUtc(),
    );
    return forecastAge >= _forecastRefreshInterval;
  }

  Future<void> _initNotifications() async {
    final firestore = ref.read(firebaseFirestoreProvider);
    final auth = ref.read(firebaseAuthProvider);
    final preferences = ref.read(sharedPreferencesProvider);
    final router = ref.read(appRouterProvider);
    final service = NotificationService(
      firestore: firestore,
      auth: auth,
      preferences: preferences,
    );

    await service.initialize(
      onOpenInbox: () {
        _refreshForegroundData();
        router.go(AppRoutePaths.alertInbox);
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const PowderMeterApp();
  }
}
