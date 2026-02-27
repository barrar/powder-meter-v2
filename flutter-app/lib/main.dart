import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;

import 'app/app.dart';
import 'app/router.dart';
import 'data/providers.dart';
import 'services/firebase_bootstrap.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz_data.initializeTimeZones();
  await initializeFirebase();

  runApp(const ProviderScope(child: _Bootstrap()));
}

class _Bootstrap extends ConsumerStatefulWidget {
  const _Bootstrap();

  @override
  ConsumerState<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends ConsumerState<_Bootstrap> {
  bool _notificationsReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_notificationsReady) {
      return;
    }

    _notificationsReady = true;
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    final api = ref.read(apiClientProvider);
    final router = ref.read(appRouterProvider);
    final service = NotificationService(api);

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
