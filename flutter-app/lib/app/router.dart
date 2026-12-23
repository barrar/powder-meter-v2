import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'route_paths.dart';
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
    initialLocation: AppRoutePaths.forecast,
    // Old web bookmarks for the native alert screens should open the forecast.
    redirect: (context, state) =>
        kIsWeb && state.uri.path != AppRoutePaths.forecast
        ? AppRoutePaths.forecast
        : null,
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
            path: AppRoutePaths.forecast,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              name: 'forecast',
              child: const ForecastScreen(),
            ),
          ),
          if (!kIsWeb) ...[
            GoRoute(
              name: 'alert-settings',
              path: AppRoutePaths.alertSettings,
              pageBuilder: (context, state) => NoTransitionPage<void>(
                key: state.pageKey,
                name: 'alert-settings',
                child: const AlertSettingsScreen(),
              ),
            ),
            GoRoute(
              name: 'alert-inbox',
              path: AppRoutePaths.alertInbox,
              pageBuilder: (context, state) => NoTransitionPage<void>(
                key: state.pageKey,
                name: 'alert-inbox',
                child: const AlertInboxScreen(),
              ),
            ),
          ],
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
    if (location.startsWith(AppRoutePaths.alertSettings)) return 1;
    if (location.startsWith(AppRoutePaths.alertInbox)) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return Scaffold(body: child);
    }

    final index = _indexForLocation(currentLocation);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (nextIndex) {
          switch (nextIndex) {
            case 0:
              context.go(AppRoutePaths.forecast);
            case 1:
              context.go(AppRoutePaths.alertSettings);
            case 2:
              context.go(AppRoutePaths.alertInbox);
          }
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(CupertinoIcons.cloud_snow_fill),
            label: 'Forecast',
          ),
          NavigationDestination(
            icon: Icon(CupertinoIcons.slider_horizontal_3),
            label: 'Alerts',
          ),
          NavigationDestination(
            icon: Icon(CupertinoIcons.bell_fill),
            label: 'Inbox',
          ),
        ],
      ),
    );
  }
}
