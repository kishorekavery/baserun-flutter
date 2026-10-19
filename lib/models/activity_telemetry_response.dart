import 'package:flutter/foundation.dart';
import 'telemetry_point_item.dart';

class ActivityTelemetryResponse {
  final String activityId;
  final String userId;
  final int totalPoints;
  final List<TelemetryPointItem> points;

  const ActivityTelemetryResponse({
    required this.activityId,
    required this.userId,
    required this.totalPoints,
    this.points = const [],
  });

  factory ActivityTelemetryResponse.fromJson(Map<String, dynamic> json) {
    final list = json['points'] as List? ?? [];
    return ActivityTelemetryResponse(
      activityId: json['activity_id'] as String? ?? '',
      userId: json['user_id']?.toString() ?? '',
      totalPoints: json['total_points'] as int? ?? list.length,
      points: list.map((p) => TelemetryPointItem.fromJson(p as Map<String, dynamic>)).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'activity_id': activityId,
        'user_id': userId,
        'total_points': totalPoints,
        'points': points.map((p) => p.toJson()).toList(),
      };

  ActivityTelemetryResponse copyWith({
    String? activityId,
    String? userId,
    int? totalPoints,
    List<TelemetryPointItem>? points,
  }) {
    return ActivityTelemetryResponse(
      activityId: activityId ?? this.activityId,
      userId: userId ?? this.userId,
      totalPoints: totalPoints ?? this.totalPoints,
      points: points ?? this.points,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ActivityTelemetryResponse &&
          runtimeType == other.runtimeType &&
          activityId == other.activityId &&
          userId == other.userId &&
          totalPoints == other.totalPoints &&
          listEquals(points, other.points);

  @override
  int get hashCode =>
      activityId.hashCode ^ userId.hashCode ^ totalPoints.hashCode ^ Object.hashAll(points);
}
