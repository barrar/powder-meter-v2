import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/alert_rule.dart';
import '../../locations/state/location_state.dart';

DateTime _asDateTime(dynamic value, {required DateTime fallback}) {
  if (value is Timestamp) {
    return value.toDate();
  }
  if (value is DateTime) {
    return value;
  }
  if (value is String) {
    return DateTime.tryParse(value)?.toUtc() ?? fallback;
  }
  return fallback;
}

AlertRule _toAlertRule(
  QueryDocumentSnapshot<Map<String, dynamic>> doc, {
  required DateTime fallback,
}) {
  final data = doc.data();
  return AlertRule(
    id: doc.id,
    locationId: data['locationId'] as String? ?? 'bachelor',
    minSnowInches: (data['minSnowInches'] as num?)?.toDouble() ?? 6,
    maxRainProbability: (data['maxRainProbability'] as num?)?.toDouble() ?? 20,
    maxWindMph: (data['maxWindMph'] as num?)?.toDouble() ?? 20,
    lookaheadDays: (data['lookaheadDays'] as num?)?.toInt() ?? 7,
    enabled: data['enabled'] as bool? ?? true,
    createdAt: _asDateTime(data['createdAt'], fallback: fallback),
    updatedAt: _asDateTime(data['updatedAt'], fallback: fallback),
  );
}

class AlertRulesController extends AsyncNotifier<List<AlertRule>> {
  CollectionReference<Map<String, dynamic>> _collection() {
    final firestore = ref.read(firebaseFirestoreProvider);
    final uid = ref.read(currentUidProvider);
    return firestore.collection('users/$uid/alertRules');
  }

  Future<List<AlertRule>> _loadRules() async {
    final fallback = DateTime.now().toUtc();
    final snapshot = await _collection()
        .orderBy('updatedAt', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => _toAlertRule(doc, fallback: fallback))
        .toList(growable: false);
  }

  @override
  Future<List<AlertRule>> build() async {
    return _loadRules();
  }

  Future<void> saveRule(AlertRule rule) async {
    final existing = state.value ?? const <AlertRule>[];
    final payload = ref.read(locationsProvider);

    final hasExisting = existing.any((item) => item.id == rule.id);
    if (!hasExisting && existing.length >= payload.maxRulesPerUser) {
      throw StateError(
        'Maximum of ${payload.maxRulesPerUser} alert rules per user.',
      );
    }
    final duplicateLocation = existing.any(
      (item) => item.id != rule.id && item.locationId == rule.locationId,
    );
    if (duplicateLocation) {
      throw StateError('Each resort can only have one rule.');
    }

    final optimistic = <AlertRule>[
      for (final item in existing)
        if (item.id != rule.id) item,
      rule,
    ];
    state = AsyncData(optimistic);

    final ruleRef = _collection().doc(rule.id);
    final existingSnapshot = await ruleRef.get();
    final updatePayload = <String, dynamic>{
      ...rule.toJsonBody(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (!existingSnapshot.exists) {
      updatePayload['createdAt'] = FieldValue.serverTimestamp();
    }
    await ruleRef.set(updatePayload, SetOptions(merge: true));

    final fallback = DateTime.now().toUtc();
    final savedSnapshot = await ruleRef.get();
    final savedData = savedSnapshot.data() ?? <String, dynamic>{};
    final saved = AlertRule(
      id: savedSnapshot.id,
      locationId: savedData['locationId'] as String? ?? rule.locationId,
      minSnowInches:
          (savedData['minSnowInches'] as num?)?.toDouble() ??
          rule.minSnowInches,
      maxRainProbability:
          (savedData['maxRainProbability'] as num?)?.toDouble() ??
          rule.maxRainProbability,
      maxWindMph:
          (savedData['maxWindMph'] as num?)?.toDouble() ?? rule.maxWindMph,
      lookaheadDays:
          (savedData['lookaheadDays'] as num?)?.toInt() ?? rule.lookaheadDays,
      enabled: savedData['enabled'] as bool? ?? rule.enabled,
      createdAt: _asDateTime(savedData['createdAt'], fallback: rule.createdAt),
      updatedAt: _asDateTime(savedData['updatedAt'], fallback: fallback),
    );
    state = AsyncData(<AlertRule>[
      for (final item in optimistic)
        if (item.id != saved.id) item,
      saved,
    ]);
  }

  Future<void> refreshRules() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return _loadRules();
    });
  }
}

final alertRulesControllerProvider =
    AsyncNotifierProvider<AlertRulesController, List<AlertRule>>(
      AlertRulesController.new,
    );

final newRuleTemplateProvider = Provider<AlertRule>((ref) {
  final payload = ref.watch(locationsProvider);
  final selected = ref.watch(selectedLocationProvider);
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
