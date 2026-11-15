import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/home_map_territory.dart';

class HomeMapResponse {
  final int activeRunnersNearby;
  final int userTerritoriesCount;
  final int clubTerritoriesCount;
  final int unclaimedTerritoriesCount;
  final List<HomeMapTerritory> territories;

  const HomeMapResponse({
    this.activeRunnersNearby = 0,
    this.userTerritoriesCount = 0,
    this.clubTerritoriesCount = 0,
    this.unclaimedTerritoriesCount = 0,
    this.territories = const [],
  });

  factory HomeMapResponse.fromJson(Map<String, dynamic> json) {
    final list = json['territories'] as List? ?? [];
    return HomeMapResponse(
      activeRunnersNearby: json['active_runners_nearby'] as int? ?? 0,
      userTerritoriesCount: json['user_territories_count'] as int? ?? 0,
      clubTerritoriesCount: json['club_territories_count'] as int? ?? 0,
      unclaimedTerritoriesCount:
          json['unclaimed_territories_count'] as int? ?? 0,
      territories: list
          .map((t) => HomeMapTerritory.fromJson(t as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'active_runners_nearby': activeRunnersNearby,
        'user_territories_count': userTerritoriesCount,
        'club_territories_count': clubTerritoriesCount,
        'unclaimed_territories_count': unclaimedTerritoriesCount,
        'territories': territories.map((t) => t.toJson()).toList(),
      };

  HomeMapResponse copyWith({
    int? activeRunnersNearby,
    int? userTerritoriesCount,
    int? clubTerritoriesCount,
    int? unclaimedTerritoriesCount,
    List<HomeMapTerritory>? territories,
  }) {
    return HomeMapResponse(
      activeRunnersNearby: activeRunnersNearby ?? this.activeRunnersNearby,
      userTerritoriesCount: userTerritoriesCount ?? this.userTerritoriesCount,
      clubTerritoriesCount: clubTerritoriesCount ?? this.clubTerritoriesCount,
      unclaimedTerritoriesCount:
          unclaimedTerritoriesCount ?? this.unclaimedTerritoriesCount,
      territories: territories ?? this.territories,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeMapResponse &&
          runtimeType == other.runtimeType &&
          activeRunnersNearby == other.activeRunnersNearby &&
          userTerritoriesCount == other.userTerritoriesCount &&
          clubTerritoriesCount == other.clubTerritoriesCount &&
          unclaimedTerritoriesCount == other.unclaimedTerritoriesCount &&
          listEquals(territories, other.territories);

  @override
  int get hashCode =>
      activeRunnersNearby.hashCode ^
      userTerritoriesCount.hashCode ^
      clubTerritoriesCount.hashCode ^
      unclaimedTerritoriesCount.hashCode ^
      Object.hashAll(territories);
}
