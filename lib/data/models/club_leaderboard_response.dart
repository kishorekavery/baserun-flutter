import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/club_leaderboard_member.dart';

class ClubLeaderboardResponse {
  final int clubId;
  final String clubName;
  final int totalMembers;
  final int totalTerritories;
  final List<ClubLeaderboardMember> leaderboard;

  const ClubLeaderboardResponse({
    required this.clubId,
    required this.clubName,
    required this.totalMembers,
    required this.totalTerritories,
    this.leaderboard = const [],
  });

  factory ClubLeaderboardResponse.fromJson(Map<String, dynamic> json) {
    final list = json['leaderboard'] as List? ?? [];
    return ClubLeaderboardResponse(
      clubId: json['club_id'] as int? ?? 0,
      clubName: json['club_name'] as String? ?? '',
      totalMembers: json['total_members'] as int? ?? 0,
      totalTerritories: json['total_territories'] as int? ?? 0,
      leaderboard: list
          .map((m) => ClubLeaderboardMember.fromJson(m as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'club_id': clubId,
        'club_name': clubName,
        'total_members': totalMembers,
        'total_territories': totalTerritories,
        'leaderboard': leaderboard.map((m) => m.toJson()).toList(),
      };

  ClubLeaderboardResponse copyWith({
    int? clubId,
    String? clubName,
    int? totalMembers,
    int? totalTerritories,
    List<ClubLeaderboardMember>? leaderboard,
  }) {
    return ClubLeaderboardResponse(
      clubId: clubId ?? this.clubId,
      clubName: clubName ?? this.clubName,
      totalMembers: totalMembers ?? this.totalMembers,
      totalTerritories: totalTerritories ?? this.totalTerritories,
      leaderboard: leaderboard ?? this.leaderboard,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClubLeaderboardResponse &&
          runtimeType == other.runtimeType &&
          clubId == other.clubId &&
          clubName == other.clubName &&
          totalMembers == other.totalMembers &&
          totalTerritories == other.totalTerritories &&
          listEquals(leaderboard, other.leaderboard);

  @override
  int get hashCode =>
      clubId.hashCode ^
      clubName.hashCode ^
      totalMembers.hashCode ^
      totalTerritories.hashCode ^
      Object.hashAll(leaderboard);
}
