import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../features/alerts/presentation/alert_inbox_screen.dart';
import '../features/alerts/presentation/alert_settings_screen.dart';
import '../features/forecast/presentation/forecast_screen.dart';

final rootNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(),
);

final appRouterProvider = Provider<GoRouter>((ref) {
  final navigatorKey = ref.watch(rootNavigatorKeyProvider);
  final analytics = ref.watch(firebaseAnalyticsProvider);

  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/forecast',
    routes: <RouteBase>[
      ShellRoute(
        observers: <NavigatorObserver>[
          FirebaseAnalyticsObserver(analytics: analytics),
        ],
        builder: (context, state, child) =>
            _RootScaffold(currentLocation: state.matchedLocation, child: child),
        routes: <RouteBase>[
          GoRoute(
            name: 'forecast',
            path: '/forecast',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              name: 'forecast',
              child: const ForecastScreen(),
            ),
          ),
          GoRoute(
            name: 'alert-settings',
            path: '/alerts/settings',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              name: 'alert-settings',
              child: const AlertSettingsScreen(),
            ),
          ),
          GoRoute(
            name: 'alert-inbox',
            path: '/alerts/inbox',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              name: 'alert-inbox',
              child: const AlertInboxScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});

class _RootScaffold extends StatelessWidget {
  const _RootScaffold({required this.currentLocation, required this.child});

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
          NavigationDestination(icon: Icon(Icons.tune), label: 'Alerts'),
          NavigationDestination(
            icon: Icon(Icons.notifications),
            label: 'Inbox',
          ),
        ],
      ),
    );
  }
}
