class ForecastStateOption {
  const ForecastStateOption({required this.id, required this.label});

  final String id;
  final String label;

  factory ForecastStateOption.fromJson(Map<String, dynamic> json) {
    return ForecastStateOption(
      id: json['id'] as String,
      label: json['label'] as String,
    );
  }
}

class ForecastGridpoint {
  const ForecastGridpoint({
    required this.office,
    required this.x,
    required this.y,
  });

  final String office;
  final int x;
  final int y;

  factory ForecastGridpoint.fromJson(Map<String, dynamic> json) {
    return ForecastGridpoint(
      office: json['office'] as String,
      x: (json['x'] as num).toInt(),
      y: (json['y'] as num).toInt(),
    );
  }
}

class ForecastLocation {
  const ForecastLocation({
    required this.id,
    required this.state,
    required this.label,
    required this.gridpoints,
    required this.timeZoneId,
  });

  final String id;
  final String state;
  final String label;
  final ForecastGridpoint gridpoints;
  final String timeZoneId;

  factory ForecastLocation.fromJson(Map<String, dynamic> json) {
    return ForecastLocation(
      id: json['id'] as String,
      state: json['state'] as String,
      label: json['label'] as String,
      gridpoints: ForecastGridpoint.fromJson(
        json['gridpoints'] as Map<String, dynamic>,
      ),
      timeZoneId: json['timeZoneId'] as String,
    );
  }
}

class LocationsPayload {
  const LocationsPayload({
    required this.states,
    required this.locations,
    required this.defaultRule,
    required this.maxRulesPerUser,
  });

  final List<ForecastStateOption> states;
  final List<ForecastLocation> locations;
  final DefaultRule defaultRule;
  final int maxRulesPerUser;

  factory LocationsPayload.fromJson(Map<String, dynamic> json) {
    final defaults = json['defaults'] as Map<String, dynamic>? ?? const {};

    return LocationsPayload(
      states: (json['states'] as List<dynamic>)
          .map(
            (item) =>
                ForecastStateOption.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false),
      locations: (json['locations'] as List<dynamic>)
          .map(
            (item) => ForecastLocation.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false),
      defaultRule: DefaultRule.fromJson(
        defaults['alertRule'] as Map<String, dynamic>? ?? const {},
      ),
      maxRulesPerUser: (defaults['maxRulesPerUser'] as num?)?.toInt() ?? 3,
    );
  }
}

class DefaultRule {
  const DefaultRule({
    required this.minSnowInches,
    required this.maxRainProbability,
    required this.maxWindMph,
    required this.lookaheadDays,
    required this.enabled,
  });

  final double minSnowInches;
  final double maxRainProbability;
  final double maxWindMph;
  final int lookaheadDays;
  final bool enabled;

  factory DefaultRule.fromJson(Map<String, dynamic> json) {
    return DefaultRule(
      minSnowInches: (json['minSnowInches'] as num?)?.toDouble() ?? 6,
      maxRainProbability:
          (json['maxRainProbability'] as num?)?.toDouble() ?? 20,
      maxWindMph: (json['maxWindMph'] as num?)?.toDouble() ?? 20,
      lookaheadDays: (json['lookaheadDays'] as num?)?.toInt() ?? 7,
      enabled: json['enabled'] as bool? ?? true,
    );
  }
}
