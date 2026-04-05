class MatchedDaySummary {
  const MatchedDaySummary({
    required this.dayKey,
    required this.snowInches,
    required this.rainProbability,
    required this.windMph,
  });

  final String dayKey;
  final double snowInches;
  final double rainProbability;
  final double windMph;

  factory MatchedDaySummary.fromJson(Map<String, dynamic> json) {
    return MatchedDaySummary(
      dayKey: json['dayKey'] as String,
      snowInches: (json['snowInches'] as num).toDouble(),
      rainProbability: (json['rainProbability'] as num).toDouble(),
      windMph: (json['windMph'] as num).toDouble(),
    );
  }
}

class AlertInboxResort {
  const AlertInboxResort({
    required this.locationId,
    required this.locationLabel,
    required this.timezone,
    required this.days,
  });

  final String locationId;
  final String locationLabel;
  final String timezone;
  final List<MatchedDaySummary> days;

  factory AlertInboxResort.fromJson(Map<String, dynamic> json) {
    return AlertInboxResort(
      locationId: json['locationId'] as String,
      locationLabel: json['locationLabel'] as String,
      timezone: json['timezone'] as String,
      days: (json['days'] as List<dynamic>)
          .map(
            (item) => MatchedDaySummary.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }
}

class AlertInboxItem {
  const AlertInboxItem({
    required this.id,
    required this.title,
    required this.body,
    required this.sentAt,
    required this.resorts,
  });

  final String id;
  final String title;
  final String body;
  final DateTime sentAt;
  final List<AlertInboxResort> resorts;

  factory AlertInboxItem.fromJson(Map<String, dynamic> json) {
    return AlertInboxItem(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      sentAt: DateTime.parse(json['sentAt'] as String),
      resorts: (json['resorts'] as List<dynamic>)
          .map(
            (item) => AlertInboxResort.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }
}

class AlertInboxResponse {
  const AlertInboxResponse({required this.items, required this.nextCursor});

  final List<AlertInboxItem> items;
  final String? nextCursor;

  factory AlertInboxResponse.fromJson(Map<String, dynamic> json) {
    return AlertInboxResponse(
      items: (json['items'] as List<dynamic>)
          .map((item) => AlertInboxItem.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      nextCursor: json['nextCursor'] as String?,
    );
  }
}
