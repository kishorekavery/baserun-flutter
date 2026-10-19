import 'package:flutter/foundation.dart';
import 'gps_point.dart';

class LocationBatch {
  final String activityId;
  final String userId;
  final List<GpsPoint> points;

  const LocationBatch({
    required this.activityId,
    required this.userId,
    this.points = const [],
  });

  factory LocationBatch.fromJson(Map<String, dynamic> json) {
    final list = json['points'] as List? ?? [];
    return LocationBatch(
      activityId: json['activity_id'] as String? ?? '',
      userId: json['user_id']?.toString() ?? '',
      points: list.map((p) => GpsPoint.fromJson(p as Map<String, dynamic>)).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'activity_id': activityId,
        'user_id': userId,
        'points': points.map((p) => p.toJson()).toList(),
      };

  LocationBatch copyWith({
    String? activityId,
    String? userId,
    List<GpsPoint>? points,
  }) {
    return LocationBatch(
      activityId: activityId ?? this.activityId,
      userId: userId ?? this.userId,
      points: points ?? this.points,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocationBatch &&
          runtimeType == other.runtimeType &&
          activityId == other.activityId &&
          userId == other.userId &&
          listEquals(points, other.points);

  @override
  int get hashCode =>
      activityId.hashCode ^ userId.hashCode ^ Object.hashAll(points);
}
