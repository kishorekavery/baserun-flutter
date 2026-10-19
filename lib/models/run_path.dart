import 'package:flutter/foundation.dart';
import 'gps_point.dart';

class RunPath {
  final String userId;
  final List<GpsPoint> points;

  const RunPath({
    required this.userId,
    this.points = const [],
  });

  factory RunPath.fromJson(Map<String, dynamic> json) {
    final list = json['points'] as List? ?? [];
    return RunPath(
      userId: json['user_id']?.toString() ?? '',
      points: list.map((p) => GpsPoint.fromJson(p as Map<String, dynamic>)).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'points': points.map((p) => p.toJson()).toList(),
      };

  RunPath copyWith({
    String? userId,
    List<GpsPoint>? points,
  }) {
    return RunPath(
      userId: userId ?? this.userId,
      points: points ?? this.points,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RunPath &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          listEquals(points, other.points);

  @override
  int get hashCode => userId.hashCode ^ Object.hashAll(points);
}
