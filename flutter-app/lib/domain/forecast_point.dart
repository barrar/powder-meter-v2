class ForecastPoint {
  const ForecastPoint({
    required this.time,
    required this.startTime,
    required this.endTime,
    required this.inches,
    required this.precipInches,
    required this.precipProbability,
    required this.temperatureF,
    required this.windMph,
    required this.windGustMph,
    required this.cloudCover,
    required this.precipitationType,
    required this.hasFreshPowder,
    required this.isBluebird,
    required this.alert,
  });

  final DateTime time;
  final DateTime startTime;
  final DateTime endTime;
  final double? inches;
  final double? precipInches;
  final double? precipProbability;
  final double? temperatureF;
  final double? windMph;
  final double? windGustMph;
  final int? cloudCover;
  final String precipitationType;
  final bool hasFreshPowder;
  final bool isBluebird;
  final String? alert;

  factory ForecastPoint.fromJson(Map<String, dynamic> json) {
    return ForecastPoint(
      time: DateTime.parse(json['time'] as String),
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      inches: (json['inches'] as num?)?.toDouble(),
      precipInches: (json['precipInches'] as num?)?.toDouble(),
      precipProbability: (json['precipProbability'] as num?)?.toDouble(),
      temperatureF: (json['temperatureF'] as num?)?.toDouble(),
      windMph: (json['windMph'] as num?)?.toDouble(),
      windGustMph: (json['windGustMph'] as num?)?.toDouble(),
      cloudCover: (json['cloudCover'] as num?)?.toInt(),
      precipitationType: json['precipitationType'] as String,
      hasFreshPowder: json['hasFreshPowder'] as bool? ?? false,
      isBluebird: json['isBluebird'] as bool? ?? false,
      alert: json['alert'] as String?,
    );
  }
}

class ForecastResponse {
  const ForecastResponse({
    required this.generatedAt,
    required this.forecast,
  });

  final DateTime generatedAt;
  final List<ForecastPoint> forecast;

  factory ForecastResponse.fromJson(Map<String, dynamic> json) {
    return ForecastResponse(
      generatedAt: DateTime.parse(json['generatedAt'] as String),
      forecast: (json['forecast'] as List<dynamic>)
          .map((item) => ForecastPoint.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
