import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/alerts/presentation/alert_inbox_screen.dart';
import '../features/alerts/presentation/alert_settings_screen.dart';
import '../features/forecast/presentation/forecast_screen.dart';

final rootNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>((ref) => GlobalKey<NavigatorState>());

final appRouterProvider = Provider<GoRouter>((ref) {
  final navigatorKey = ref.watch(rootNavigatorKeyProvider);

  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/forecast',
    routes: <RouteBase>[
      ShellRoute(
        builder: (context, state, child) => _RootScaffold(
          currentLocation: state.matchedLocation,
          child: child,
        ),
        routes: <RouteBase>[
          GoRoute(
            path: '/forecast',
            pageBuilder: (context, state) => const NoTransitionPage<void>(child: ForecastScreen()),
          ),
          GoRoute(
            path: '/alerts/settings',
            pageBuilder: (context, state) => const NoTransitionPage<void>(child: AlertSettingsScreen()),
          ),
          GoRoute(
            path: '/alerts/inbox',
            pageBuilder: (context, state) => const NoTransitionPage<void>(child: AlertInboxScreen()),
          ),
        ],
      ),
    ],
  );
});

class _RootScaffold extends StatelessWidget {
  const _RootScaffold({
    required this.currentLocation,
    required this.child,
  });

  final String currentLocation;
  final Widget child;

  int _indexForLocation(String location) {
    if (location.startsWith('/alerts/settings')) return 1;
    if (location.startsWith('/alerts/inbox')) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final index = _indexForLocation(currentLocation);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (nextIndex) {
          switch (nextIndex) {
            case 0:
              context.go('/forecast');
            case 1:
              context.go('/alerts/settings');
            case 2:
              context.go('/alerts/inbox');
          }
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.snowing), label: 'Forecast'),
          NavigationDestination(icon: Icon(Icons.tune), label: 'Rules'),
          NavigationDestination(icon: Icon(Icons.notifications), label: 'Inbox'),
        ],
      ),
    );
  }
}
