import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/gps_point.dart';

class ClaimFromRunRequest {
  final String activityId;
  final String? territoryName;
  final double? areaKm2;
  final double? perimeterKm;
  final List<GpsPoint>? points;

  const ClaimFromRunRequest({
    required this.activityId,
    this.territoryName,
    this.areaKm2,
    this.perimeterKm,
    this.points,
  });

  factory ClaimFromRunRequest.fromJson(Map<String, dynamic> json) {
    final rawPoints = json['points'] as List?;
    return ClaimFromRunRequest(
      activityId: json['activity_id'] as String? ?? '',
      territoryName: json['territory_name'] as String?,
      areaKm2: (json['area_km2'] as num?)?.toDouble(),
      perimeterKm: (json['perimeter_km'] as num?)?.toDouble(),
      points: rawPoints
          ?.map((p) => GpsPoint.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'activity_id': activityId,
        if (territoryName != null) 'territory_name': territoryName,
        if (areaKm2 != null) 'area_km2': areaKm2,
        if (perimeterKm != null) 'perimeter_km': perimeterKm,
        if (points != null) 'points': points!.map((p) => p.toJson()).toList(),
      };

  ClaimFromRunRequest copyWith({
    String? activityId,
    String? territoryName,
    double? areaKm2,
    double? perimeterKm,
    List<GpsPoint>? points,
  }) {
    return ClaimFromRunRequest(
      activityId: activityId ?? this.activityId,
      territoryName: territoryName ?? this.territoryName,
      areaKm2: areaKm2 ?? this.areaKm2,
      perimeterKm: perimeterKm ?? this.perimeterKm,
      points: points ?? this.points,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClaimFromRunRequest &&
          runtimeType == other.runtimeType &&
          activityId == other.activityId &&
          territoryName == other.territoryName &&
          areaKm2 == other.areaKm2 &&
          perimeterKm == other.perimeterKm &&
          listEquals(points, other.points);

  @override
  int get hashCode =>
      activityId.hashCode ^
      territoryName.hashCode ^
      areaKm2.hashCode ^
      perimeterKm.hashCode ^
      Object.hashAll(points ?? const []);
}
