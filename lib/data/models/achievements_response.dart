import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/achievement_item.dart';

class AchievementsResponse {
  final String userId;
  final int totalBadges;
  final List<AchievementItem> achievements;

  const AchievementsResponse({
    required this.userId,
    required this.totalBadges,
    this.achievements = const [],
  });

  factory AchievementsResponse.fromJson(Map<String, dynamic> json) {
    final list = json['achievements'] as List? ?? [];
    return AchievementsResponse(
      userId: json['user_id']?.toString() ?? '',
      totalBadges: json['total_badges'] as int? ?? list.length,
      achievements: list
          .map((a) => AchievementItem.fromJson(a as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'total_badges': totalBadges,
        'achievements': achievements.map((a) => a.toJson()).toList(),
      };

  AchievementsResponse copyWith({
    String? userId,
    int? totalBadges,
    List<AchievementItem>? achievements,
  }) {
    return AchievementsResponse(
      userId: userId ?? this.userId,
      totalBadges: totalBadges ?? this.totalBadges,
      achievements: achievements ?? this.achievements,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AchievementsResponse &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          totalBadges == other.totalBadges &&
          listEquals(achievements, other.achievements);

  @override
  int get hashCode =>
      userId.hashCode ^ totalBadges.hashCode ^ Object.hashAll(achievements);
}
