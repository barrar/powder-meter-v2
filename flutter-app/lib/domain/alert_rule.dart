class AlertRule {
  const AlertRule({
    required this.id,
    required this.locationId,
    required this.minSnowInches,
    required this.maxRainProbability,
    required this.maxWindMph,
    required this.lookaheadDays,
    required this.enabled,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String locationId;
  final double minSnowInches;
  final double maxRainProbability;
  final double maxWindMph;
  final int lookaheadDays;
  final bool enabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory AlertRule.fromJson(Map<String, dynamic> json) {
    return AlertRule(
      id: json['id'] as String,
      locationId: json['locationId'] as String,
      minSnowInches: (json['minSnowInches'] as num).toDouble(),
      maxRainProbability: (json['maxRainProbability'] as num).toDouble(),
      maxWindMph: (json['maxWindMph'] as num).toDouble(),
      lookaheadDays: (json['lookaheadDays'] as num).toInt(),
      enabled: json['enabled'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJsonBody() {
    return {
      'locationId': locationId,
      'minSnowInches': minSnowInches,
      'maxRainProbability': maxRainProbability,
      'maxWindMph': maxWindMph,
      'lookaheadDays': lookaheadDays,
      'enabled': enabled,
    };
  }

  AlertRule copyWith({
    String? id,
    String? locationId,
    double? minSnowInches,
    double? maxRainProbability,
    double? maxWindMph,
    int? lookaheadDays,
    bool? enabled,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AlertRule(
      id: id ?? this.id,
      locationId: locationId ?? this.locationId,
      minSnowInches: minSnowInches ?? this.minSnowInches,
      maxRainProbability: maxRainProbability ?? this.maxRainProbability,
      maxWindMph: maxWindMph ?? this.maxWindMph,
      lookaheadDays: lookaheadDays ?? this.lookaheadDays,
      enabled: enabled ?? this.enabled,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
