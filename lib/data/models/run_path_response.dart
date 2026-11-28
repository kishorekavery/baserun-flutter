import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/gps_point.dart';

class RunPathResponse {
  final String activityId;
  final int totalPoints;
  final List<GpsPoint> path;

  const RunPathResponse({
    required this.activityId,
    required this.totalPoints,
    this.path = const [],
  });

  factory RunPathResponse.fromJson(Map<String, dynamic> json) {
    final list = json['path'] as List? ?? [];
    return RunPathResponse(
      activityId: json['activity_id'] as String? ?? '',
      totalPoints: json['total_points'] as int? ?? list.length,
      path: list
          .map((p) => GpsPoint.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'activity_id': activityId,
        'total_points': totalPoints,
        'path': path.map((p) => p.toJson()).toList(),
      };

  RunPathResponse copyWith({
    String? activityId,
    int? totalPoints,
    List<GpsPoint>? path,
  }) {
    return RunPathResponse(
      activityId: activityId ?? this.activityId,
      totalPoints: totalPoints ?? this.totalPoints,
      path: path ?? this.path,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RunPathResponse &&
          runtimeType == other.runtimeType &&
          activityId == other.activityId &&
          totalPoints == other.totalPoints &&
          listEquals(path, other.path);

  @override
  int get hashCode =>
      activityId.hashCode ^ totalPoints.hashCode ^ Object.hashAll(path);
}
