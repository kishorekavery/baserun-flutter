import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/gps_point.dart';

class FinishRunRequest {
  final int? steps;
  final int? calories;
  final double? elevationGainM;
  final double? distanceKm;
  final int? activeSeconds;
  final double? endLatitude;
  final double? endLongitude;
  final List<GpsPoint>? points;

  const FinishRunRequest({
    this.steps,
    this.calories,
    this.elevationGainM,
    this.distanceKm,
    this.activeSeconds,
    this.endLatitude,
    this.endLongitude,
    this.points,
  });

  factory FinishRunRequest.fromJson(Map<String, dynamic> json) {
    final rawPoints = json['points'] as List?;
    return FinishRunRequest(
      steps: ((json['total_steps'] ?? json['steps']) as num?)?.toInt(),
      calories: json['calories'] as int?,
      elevationGainM: (json['elevation_gain_m'] as num?)?.toDouble(),
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      activeSeconds: (json['active_seconds'] as num?)?.toInt(),
      endLatitude: (json['end_latitude'] as num?)?.toDouble(),
      endLongitude: (json['end_longitude'] as num?)?.toDouble(),
      points: rawPoints
          ?.map((p) => GpsPoint.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (steps != null) {
      // v2 names it `total_steps`; older backends read `steps`.
      map['total_steps'] = steps;
      map['steps'] = steps;
    }
    if (calories != null) map['calories'] = calories;
    if (elevationGainM != null) map['elevation_gain_m'] = elevationGainM;
    if (distanceKm != null) map['distance_km'] = distanceKm;
    if (activeSeconds != null) map['active_seconds'] = activeSeconds;
    if (endLatitude != null) map['end_latitude'] = endLatitude;
    if (endLongitude != null) map['end_longitude'] = endLongitude;
    if (points != null) map['points'] = points!.map((p) => p.toJson()).toList();
    return map;
  }

  FinishRunRequest copyWith({
    int? steps,
    int? calories,
    double? elevationGainM,
    double? distanceKm,
    int? activeSeconds,
    double? endLatitude,
    double? endLongitude,
    List<GpsPoint>? points,
  }) {
    return FinishRunRequest(
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      elevationGainM: elevationGainM ?? this.elevationGainM,
      distanceKm: distanceKm ?? this.distanceKm,
      activeSeconds: activeSeconds ?? this.activeSeconds,
      endLatitude: endLatitude ?? this.endLatitude,
      endLongitude: endLongitude ?? this.endLongitude,
      points: points ?? this.points,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinishRunRequest &&
          runtimeType == other.runtimeType &&
          steps == other.steps &&
          calories == other.calories &&
          elevationGainM == other.elevationGainM &&
          distanceKm == other.distanceKm &&
          activeSeconds == other.activeSeconds &&
          endLatitude == other.endLatitude &&
          endLongitude == other.endLongitude &&
          listEquals(points, other.points);

  @override
  int get hashCode =>
      steps.hashCode ^
      calories.hashCode ^
      elevationGainM.hashCode ^
      distanceKm.hashCode ^
      activeSeconds.hashCode ^
      endLatitude.hashCode ^
      endLongitude.hashCode ^
      Object.hashAll(points ?? const []);
}
