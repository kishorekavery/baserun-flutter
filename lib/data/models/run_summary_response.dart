import 'package:flutter/foundation.dart';

class RunSummaryResponse {
  final String activityId;
  final String userId;
  final String title;
  final String status;
  final String dateFormatted;
  final double distanceKm;
  final int? durationSeconds;
  final String durationFormatted;
  final String paceFormatted;
  final int steps;
  final int calories;
  final double avgSpeedKmh;
  final double elevationGainM;
  final bool? isLoopClosed;
  final bool canClaimTerritory;
  final bool isClaimed;
  final double? suggestedAreaKm2;
  final String? polygonWkt;
  final List<String> badgesEarned;

  const RunSummaryResponse({
    required this.activityId,
    required this.userId,
    required this.title,
    required this.status,
    required this.dateFormatted,
    required this.distanceKm,
    this.durationSeconds,
    required this.durationFormatted,
    required this.paceFormatted,
    required this.steps,
    required this.calories,
    required this.avgSpeedKmh,
    required this.elevationGainM,
    this.isLoopClosed,
    required this.canClaimTerritory,
    this.isClaimed = false,
    this.suggestedAreaKm2,
    this.polygonWkt,
    this.badgesEarned = const [],
  });

  factory RunSummaryResponse.fromJson(Map<String, dynamic> json) {
    return RunSummaryResponse(
      activityId: json['activity_id'] as String? ?? '',
      userId: json['user_id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
      dateFormatted: json['date_formatted'] as String? ?? '',
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0.0,
      durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
      durationFormatted: json['duration_formatted'] as String? ?? '',
      paceFormatted: json['pace_formatted'] as String? ?? '',
      steps: ((json['steps'] ?? json['total_steps']) as num?)?.toInt() ?? 0,
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      avgSpeedKmh: (json['avg_speed_kmh'] as num?)?.toDouble() ?? 0.0,
      elevationGainM: (json['elevation_gain_m'] as num?)?.toDouble() ?? 0.0,
      isLoopClosed: json['is_loop_closed'] as bool?,
      canClaimTerritory: json['can_claim_territory'] as bool? ?? false,
      isClaimed: json['is_claimed'] as bool? ?? false,
      suggestedAreaKm2: (json['suggested_area_km2'] as num?)?.toDouble(),
      polygonWkt: json['polygon_wkt'] as String?,
      badgesEarned:
          (json['badges_earned'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'activity_id': activityId,
        'user_id': userId,
        'title': title,
        'status': status,
        'date_formatted': dateFormatted,
        'distance_km': distanceKm,
        if (durationSeconds != null) 'duration_seconds': durationSeconds,
        'duration_formatted': durationFormatted,
        'pace_formatted': paceFormatted,
        'steps': steps,
        'calories': calories,
        'avg_speed_kmh': avgSpeedKmh,
        'elevation_gain_m': elevationGainM,
        if (isLoopClosed != null) 'is_loop_closed': isLoopClosed,
        'can_claim_territory': canClaimTerritory,
        'is_claimed': isClaimed,
        if (suggestedAreaKm2 != null) 'suggested_area_km2': suggestedAreaKm2,
        if (polygonWkt != null) 'polygon_wkt': polygonWkt,
        'badges_earned': badgesEarned,
      };

  RunSummaryResponse copyWith({
    String? activityId,
    String? userId,
    String? title,
    String? status,
    String? dateFormatted,
    double? distanceKm,
    int? durationSeconds,
    String? durationFormatted,
    String? paceFormatted,
    int? steps,
    int? calories,
    double? avgSpeedKmh,
    double? elevationGainM,
    bool? isLoopClosed,
    bool? canClaimTerritory,
    bool? isClaimed,
    double? suggestedAreaKm2,
    String? polygonWkt,
    List<String>? badgesEarned,
  }) {
    return RunSummaryResponse(
      activityId: activityId ?? this.activityId,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      status: status ?? this.status,
      dateFormatted: dateFormatted ?? this.dateFormatted,
      distanceKm: distanceKm ?? this.distanceKm,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      durationFormatted: durationFormatted ?? this.durationFormatted,
      paceFormatted: paceFormatted ?? this.paceFormatted,
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      avgSpeedKmh: avgSpeedKmh ?? this.avgSpeedKmh,
      elevationGainM: elevationGainM ?? this.elevationGainM,
      isLoopClosed: isLoopClosed ?? this.isLoopClosed,
      canClaimTerritory: canClaimTerritory ?? this.canClaimTerritory,
      isClaimed: isClaimed ?? this.isClaimed,
      suggestedAreaKm2: suggestedAreaKm2 ?? this.suggestedAreaKm2,
      polygonWkt: polygonWkt ?? this.polygonWkt,
      badgesEarned: badgesEarned ?? this.badgesEarned,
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
          durationSeconds == other.durationSeconds &&
          durationFormatted == other.durationFormatted &&
          paceFormatted == other.paceFormatted &&
          steps == other.steps &&
          calories == other.calories &&
          avgSpeedKmh == other.avgSpeedKmh &&
          elevationGainM == other.elevationGainM &&
          isLoopClosed == other.isLoopClosed &&
          canClaimTerritory == other.canClaimTerritory &&
          isClaimed == other.isClaimed &&
          suggestedAreaKm2 == other.suggestedAreaKm2 &&
          polygonWkt == other.polygonWkt &&
          listEquals(badgesEarned, other.badgesEarned);

  @override
  int get hashCode =>
      activityId.hashCode ^
      userId.hashCode ^
      title.hashCode ^
      status.hashCode ^
      dateFormatted.hashCode ^
      distanceKm.hashCode ^
      durationSeconds.hashCode ^
      durationFormatted.hashCode ^
      paceFormatted.hashCode ^
      steps.hashCode ^
      calories.hashCode ^
      avgSpeedKmh.hashCode ^
      elevationGainM.hashCode ^
      isLoopClosed.hashCode ^
      canClaimTerritory.hashCode ^
      isClaimed.hashCode ^
      suggestedAreaKm2.hashCode ^
      polygonWkt.hashCode ^
      Object.hashAll(badgesEarned);
}
