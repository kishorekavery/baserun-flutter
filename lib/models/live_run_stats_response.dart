class LiveRunStatsResponse {
  final String activityId;
  final String status;
  final double distanceKm;
  final int durationSeconds;
  final String durationFormatted;
  final String paceFormatted;
  final double currentSpeedKmh;
  final int pointsCount;

  const LiveRunStatsResponse({
    required this.activityId,
    required this.status,
    required this.distanceKm,
    required this.durationSeconds,
    required this.durationFormatted,
    required this.paceFormatted,
    required this.currentSpeedKmh,
    required this.pointsCount,
  });

  factory LiveRunStatsResponse.fromJson(Map<String, dynamic> json) {
    return LiveRunStatsResponse(
      activityId: json['activity_id'] as String? ?? '',
      status: json['status'] as String? ?? '',
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0.0,
      durationSeconds: json['duration_seconds'] as int? ?? 0,
      durationFormatted: json['duration_formatted'] as String? ?? '',
      paceFormatted: json['pace_formatted'] as String? ?? '',
      currentSpeedKmh: (json['current_speed_kmh'] as num?)?.toDouble() ?? 0.0,
      pointsCount: json['points_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'activity_id': activityId,
        'status': status,
        'distance_km': distanceKm,
        'duration_seconds': durationSeconds,
        'duration_formatted': durationFormatted,
        'pace_formatted': paceFormatted,
        'current_speed_kmh': currentSpeedKmh,
        'points_count': pointsCount,
      };

  LiveRunStatsResponse copyWith({
    String? activityId,
    String? status,
    double? distanceKm,
    int? durationSeconds,
    String? durationFormatted,
    String? paceFormatted,
    double? currentSpeedKmh,
    int? pointsCount,
  }) {
    return LiveRunStatsResponse(
      activityId: activityId ?? this.activityId,
      status: status ?? this.status,
      distanceKm: distanceKm ?? this.distanceKm,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      durationFormatted: durationFormatted ?? this.durationFormatted,
      paceFormatted: paceFormatted ?? this.paceFormatted,
      currentSpeedKmh: currentSpeedKmh ?? this.currentSpeedKmh,
      pointsCount: pointsCount ?? this.pointsCount,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LiveRunStatsResponse &&
          runtimeType == other.runtimeType &&
          activityId == other.activityId &&
          status == other.status &&
          distanceKm == other.distanceKm &&
          durationSeconds == other.durationSeconds &&
          durationFormatted == other.durationFormatted &&
          paceFormatted == other.paceFormatted &&
          currentSpeedKmh == other.currentSpeedKmh &&
          pointsCount == other.pointsCount;

  @override
  int get hashCode =>
      activityId.hashCode ^
      status.hashCode ^
      distanceKm.hashCode ^
      durationSeconds.hashCode ^
      durationFormatted.hashCode ^
      paceFormatted.hashCode ^
      currentSpeedKmh.hashCode ^
      pointsCount.hashCode;
}
