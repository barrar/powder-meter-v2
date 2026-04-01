import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/alert_inbox_item.dart';

DateTime _asDateTime(dynamic value) {
  if (value is Timestamp) {
    return value.toDate();
  }
  if (value is DateTime) {
    return value;
  }
  if (value is String) {
    return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}

double _asDouble(dynamic value) => (value as num?)?.toDouble() ?? 0;

final inboxProvider = FutureProvider<AlertInboxResponse>((ref) async {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final uid = ref.watch(currentUidProvider);
  final snapshot = await firestore
      .collection('users/$uid/alertInbox')
      .orderBy('sentAt', descending: true)
      .limit(25)
      .get();

  final items = snapshot.docs
      .map((doc) {
        final data = doc.data();
        final resortsRaw =
            data['resorts'] as List<dynamic>? ?? const <dynamic>[];
        final resorts = resortsRaw
            .whereType<Map<String, dynamic>>()
            .map((resort) {
              final daysRaw =
                  resort['days'] as List<dynamic>? ?? const <dynamic>[];
              final days = daysRaw
                  .whereType<Map<String, dynamic>>()
                  .map(
                    (day) => MatchedDaySummary(
                      dayKey: day['dayKey'] as String? ?? '',
                      snowInches: _asDouble(day['snowInches']),
                      rainProbability: _asDouble(day['rainProbability']),
                      windMph: _asDouble(day['windMph']),
                    ),
                  )
                  .toList(growable: false);

              return AlertInboxResort(
                locationId: resort['locationId'] as String? ?? '',
                locationLabel: resort['locationLabel'] as String? ?? '',
                timezone: resort['timezone'] as String? ?? 'UTC',
                days: days,
              );
            })
            .toList(growable: false);

        return AlertInboxItem(
          id: doc.id,
          title: data['title'] as String? ?? '',
          body: data['body'] as String? ?? '',
          sentAt: _asDateTime(data['sentAt']),
          resorts: resorts,
        );
      })
      .toList(growable: false);

  final nextCursor = items.length == 25
      ? items.last.sentAt.toUtc().toIso8601String()
      : null;
  return AlertInboxResponse(items: items, nextCursor: nextCursor);
});
