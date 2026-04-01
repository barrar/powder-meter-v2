import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;

import 'app/app.dart';
import 'app/router.dart';
import 'data/providers.dart';
import 'features/forecast/state/forecast_state.dart';
import 'features/locations/state/location_state.dart';
import 'services/firebase_bootstrap.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  tz_data.initializeTimeZones();
  final prefsFuture = SharedPreferences.getInstance();
  final firebaseFuture = initializeFirebase();
  final prefs = await prefsFuture;
  await firebaseFuture;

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

class _BootstrapState extends ConsumerState<_Bootstrap> {
  bool _notificationsReady = false;
  bool _forecastPrefetchStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_notificationsReady) {
      return;
    }

    _notificationsReady = true;
    _initNotifications();

    if (_forecastPrefetchStarted) {
      return;
    }
    _forecastPrefetchStarted = true;
    ref.read(forecastProvider.future);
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
        router.go('/alerts/inbox');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return const PowderMeterApp();
  }
}
