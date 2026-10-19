class RunSummaryResponse {
  final String activityId;
  final String userId;
  final String title;
  final String status;
  final String dateFormatted;
  final double distanceKm;
  final String durationFormatted;
  final String paceFormatted;
  final int steps;
  final int calories;
  final double avgSpeedKmh;
  final double elevationGainM;
  final bool canClaimTerritory;
  final String? polygonWkt;

  const RunSummaryResponse({
    required this.activityId,
    required this.userId,
    required this.title,
    required this.status,
    required this.dateFormatted,
    required this.distanceKm,
    required this.durationFormatted,
    required this.paceFormatted,
    required this.steps,
    required this.calories,
    required this.avgSpeedKmh,
    required this.elevationGainM,
    required this.canClaimTerritory,
    this.polygonWkt,
  });

  factory RunSummaryResponse.fromJson(Map<String, dynamic> json) {
    return RunSummaryResponse(
      activityId: json['activity_id'] as String? ?? '',
      userId: json['user_id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
      dateFormatted: json['date_formatted'] as String? ?? '',
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0.0,
      durationFormatted: json['duration_formatted'] as String? ?? '',
      paceFormatted: json['pace_formatted'] as String? ?? '',
      steps: json['steps'] as int? ?? 0,
      calories: json['calories'] as int? ?? 0,
      avgSpeedKmh: (json['avg_speed_kmh'] as num?)?.toDouble() ?? 0.0,
      elevationGainM: (json['elevation_gain_m'] as num?)?.toDouble() ?? 0.0,
      canClaimTerritory: json['can_claim_territory'] as bool? ?? false,
      polygonWkt: json['polygon_wkt'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'activity_id': activityId,
        'user_id': userId,
        'title': title,
        'status': status,
        'date_formatted': dateFormatted,
        'distance_km': distanceKm,
        'duration_formatted': durationFormatted,
        'pace_formatted': paceFormatted,
        'steps': steps,
        'calories': calories,
        'avg_speed_kmh': avgSpeedKmh,
        'elevation_gain_m': elevationGainM,
        'can_claim_territory': canClaimTerritory,
        if (polygonWkt != null) 'polygon_wkt': polygonWkt,
      };

  RunSummaryResponse copyWith({
    String? activityId,
    String? userId,
    String? title,
    String? status,
    String? dateFormatted,
    double? distanceKm,
    String? durationFormatted,
    String? paceFormatted,
    int? steps,
    int? calories,
    double? avgSpeedKmh,
    double? elevationGainM,
    bool? canClaimTerritory,
    String? polygonWkt,
  }) {
    return RunSummaryResponse(
      activityId: activityId ?? this.activityId,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      status: status ?? this.status,
      dateFormatted: dateFormatted ?? this.dateFormatted,
      distanceKm: distanceKm ?? this.distanceKm,
      durationFormatted: durationFormatted ?? this.durationFormatted,
      paceFormatted: paceFormatted ?? this.paceFormatted,
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      avgSpeedKmh: avgSpeedKmh ?? this.avgSpeedKmh,
      elevationGainM: elevationGainM ?? this.elevationGainM,
      canClaimTerritory: canClaimTerritory ?? this.canClaimTerritory,
      polygonWkt: polygonWkt ?? this.polygonWkt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RunSummaryResponse &&
          runtimeType == other.runtimeType &&
          activityId == other.activityId &&
          userId == other.userId &&
          title == other.title &&
          status == other.status &&
          dateFormatted == other.dateFormatted &&
          distanceKm == other.distanceKm &&
          durationFormatted == other.durationFormatted &&
          paceFormatted == other.paceFormatted &&
          steps == other.steps &&
          calories == other.calories &&
          avgSpeedKmh == other.avgSpeedKmh &&
          elevationGainM == other.elevationGainM &&
          canClaimTerritory == other.canClaimTerritory &&
          polygonWkt == other.polygonWkt;

  @override
  int get hashCode =>
      activityId.hashCode ^
      userId.hashCode ^
      title.hashCode ^
      status.hashCode ^
      dateFormatted.hashCode ^
      distanceKm.hashCode ^
      durationFormatted.hashCode ^
      paceFormatted.hashCode ^
      steps.hashCode ^
      calories.hashCode ^
      avgSpeedKmh.hashCode ^
      elevationGainM.hashCode ^
      canClaimTerritory.hashCode ^
      polygonWkt.hashCode;
}
