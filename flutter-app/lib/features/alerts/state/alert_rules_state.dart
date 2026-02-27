import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/alert_rule.dart';
import '../../locations/state/location_state.dart';

class AlertRulesController extends AsyncNotifier<List<AlertRule>> {
  @override
  Future<List<AlertRule>> build() async {
    final api = ref.watch(apiClientProvider);
    return api.getAlertRules();
  }

  Future<void> saveRule(AlertRule rule) async {
    final api = ref.read(apiClientProvider);
    final existing = state.valueOrNull ?? const <AlertRule>[];

    final optimistic = <AlertRule>[for (final item in existing) if (item.id != rule.id) item, rule];
    state = AsyncData(optimistic);

    final saved = await api.upsertAlertRule(rule);
    state = AsyncData(<AlertRule>[for (final item in optimistic) if (item.id != saved.id) item, saved]);
  }

  Future<void> refreshRules() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final api = ref.read(apiClientProvider);
      return api.getAlertRules();
    });
  }
}

final alertRulesControllerProvider =
    AsyncNotifierProvider<AlertRulesController, List<AlertRule>>(AlertRulesController.new);

final newRuleTemplateProvider = Provider<AlertRule?>((ref) {
  final payload = ref.watch(locationsProvider).valueOrNull;
  if (payload == null || payload.locations.isEmpty) {
    return null;
  }

  final selected = ref.watch(selectedLocationProvider) ?? payload.locations.first;
  final defaults = payload.defaultRule;
  final now = DateTime.now().toUtc();
  final id = 'rule_${DateTime.now().millisecondsSinceEpoch}';

  return AlertRule(
    id: id,
    locationId: selected.id,
    minSnowInches: defaults.minSnowInches,
    maxRainProbability: defaults.maxRainProbability,
    maxWindMph: defaults.maxWindMph,
    lookaheadDays: defaults.lookaheadDays,
    enabled: defaults.enabled,
    createdAt: now,
    updatedAt: now,
  );
});
