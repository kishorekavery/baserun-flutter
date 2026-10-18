class AppConfigModel {
  final String appName;
  final String tagline;
  final String version;
  final String activeSeason;
  final String welcomeQuote;

  const AppConfigModel({
    required this.appName,
    required this.tagline,
    required this.version,
    required this.activeSeason,
    required this.welcomeQuote,
  });

  factory AppConfigModel.fromJson(Map<String, dynamic> json) {
    return AppConfigModel(
      appName: json['app_name'] as String? ?? 'Run to Claim',
      tagline: json['tagline'] as String? ??
          'YOUR RUN. YOUR TERRITORY. A BIGGER WORLD.',
      version: json['version'] as String? ?? '1.0.0',
      activeSeason:
          json['active_season'] as String? ?? 'Season 1: Coastal Turf Wars',
      welcomeQuote:
          json['welcome_quote'] as String? ?? 'Run. Explore. Claim. Belong.',
    );
  }
}

class HomeMapTerritoryModel {
  final int id;
  final String name;
  final String ownerId;
  final String ownerUsername;
  final String ownerColor;
  final String? clubName;
  final String? clubColor;
  final double areaKm2;
  final String polygonWkt;
  final bool isUserTerritory;
  final bool isClubTerritory;

  const HomeMapTerritoryModel({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.ownerUsername,
    required this.ownerColor,
    this.clubName,
    this.clubColor,
    required this.areaKm2,
    required this.polygonWkt,
    required this.isUserTerritory,
    required this.isClubTerritory,
  });

  factory HomeMapTerritoryModel.fromJson(Map<String, dynamic> json) {
    return HomeMapTerritoryModel(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      ownerId: json['owner_id']?.toString() ?? '',
      ownerUsername: json['owner_username'] as String? ?? 'runner',
      ownerColor: json['owner_color'] as String? ?? '#00E5FF',
      clubName: json['club_name'] as String?,
      clubColor: json['club_color'] as String?,
      areaKm2: (json['area_km2'] as num?)?.toDouble() ?? 1.5,
      polygonWkt: json['polygon_wkt'] as String? ?? '',
      isUserTerritory: json['is_user_territory'] as bool? ?? false,
      isClubTerritory: json['is_club_territory'] as bool? ?? false,
    );
  }
}

class HomeMapModel {
  final int activeRunnersNearby;
  final int userTerritoriesCount;
  final int clubTerritoriesCount;
  final int unclaimedTerritoriesCount;
  final List<HomeMapTerritoryModel> territories;

  const HomeMapModel({
    required this.activeRunnersNearby,
    required this.userTerritoriesCount,
    required this.clubTerritoriesCount,
    required this.unclaimedTerritoriesCount,
    required this.territories,
  });

  factory HomeMapModel.fromJson(Map<String, dynamic> json) {
    final list = json['territories'] as List? ?? [];
    return HomeMapModel(
      activeRunnersNearby: json['active_runners_nearby'] as int? ?? 42,
      userTerritoriesCount: json['user_territories_count'] as int? ?? 1,
      clubTerritoriesCount: json['club_territories_count'] as int? ?? 1,
      unclaimedTerritoriesCount:
          json['unclaimed_territories_count'] as int? ?? 8,
      territories: list
          .map((t) =>
              HomeMapTerritoryModel.fromJson(t as Map<String, dynamic>))
          .toList(),
    );
  }
}

class StartRunResponseModel {
  final String activityId;
  final String userId;
  final String title;
  final String status;
  final String startTime;
  final String message;

  const StartRunResponseModel({
    required this.activityId,
    required this.userId,
    required this.title,
    required this.status,
    required this.startTime,
    required this.message,
  });

  factory StartRunResponseModel.fromJson(Map<String, dynamic> json) {
    return StartRunResponseModel(
      activityId: json['activity_id'] as String? ?? '',
      userId: json['user_id']?.toString() ?? '',
      title: json['title'] as String? ?? 'City Run',
      status: json['status'] as String? ?? 'running',
      startTime: json['start_time'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

class LiveRunStatsModel {
  final String activityId;
  final String status;
  final double distanceKm;
  final int durationSeconds;
  final String durationFormatted;
  final String paceFormatted;
  final double currentSpeedKmh;
  final int pointsCount;

  const LiveRunStatsModel({
    required this.activityId,
    required this.status,
    required this.distanceKm,
    required this.durationSeconds,
    required this.durationFormatted,
    required this.paceFormatted,
    required this.currentSpeedKmh,
    required this.pointsCount,
  });

  factory LiveRunStatsModel.fromJson(Map<String, dynamic> json) {
    return LiveRunStatsModel(
      activityId: json['activity_id'] as String? ?? '',
      status: json['status'] as String? ?? 'running',
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 5.21,
      durationSeconds: json['duration_seconds'] as int? ?? 1938,
      durationFormatted: json['duration_formatted'] as String? ?? '32:18',
      paceFormatted: json['pace_formatted'] as String? ?? "6'11\" /km",
      currentSpeedKmh: (json['current_speed_kmh'] as num?)?.toDouble() ?? 9.7,
      pointsCount: json['points_count'] as int? ?? 42,
    );
  }
}

class RunSummaryModel {
  final String activityId;
  final String userId;
  final String title;
  final String status;
  final String dateFormatted;
  final double distanceKm;
  final String durationFormatted;
  final String paceFormatted;
  final int steps;
  final int calories;
  final double avgSpeedKmh;
  final double elevationGainM;
  final bool canClaimTerritory;

  const RunSummaryModel({
    required this.activityId,
    required this.userId,
    required this.title,
    required this.status,
    required this.dateFormatted,
    required this.distanceKm,
    required this.durationFormatted,
    required this.paceFormatted,
    required this.steps,
    required this.calories,
    required this.avgSpeedKmh,
    required this.elevationGainM,
    required this.canClaimTerritory,
  });

  factory RunSummaryModel.fromJson(Map<String, dynamic> json) {
    return RunSummaryModel(
      activityId: json['activity_id'] as String? ?? '',
      userId: json['user_id']?.toString() ?? '',
      title: json['title'] as String? ?? 'Marina Beach Loop',
      status: json['status'] as String? ?? 'finished',
      dateFormatted:
          json['date_formatted'] as String? ?? 'Nov 10, 2024 • 6:42 AM',
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 5.21,
      durationFormatted: json['duration_formatted'] as String? ?? '32:18',
      paceFormatted: json['pace_formatted'] as String? ?? "6'11\" /km",
      steps: json['steps'] as int? ?? 6982,
      calories: json['calories'] as int? ?? 412,
      avgSpeedKmh: (json['avg_speed_kmh'] as num?)?.toDouble() ?? 9.7,
      elevationGainM: (json['elevation_gain_m'] as num?)?.toDouble() ?? 12.0,
      canClaimTerritory: json['can_claim_territory'] as bool? ?? true,
    );
  }
}

class TerritoryClaimedModel {
  final String status;
  final String message;
  final int territoryId;
  final String territoryName;
  final double areaKm2;
  final double perimeterKm;
  final String ownerUsername;
  final String ownerAvatar;
  final String shareText;

  const TerritoryClaimedModel({
    required this.status,
    required this.message,
    required this.territoryId,
    required this.territoryName,
    required this.areaKm2,
    required this.perimeterKm,
    required this.ownerUsername,
    required this.ownerAvatar,
    required this.shareText,
  });

  factory TerritoryClaimedModel.fromJson(Map<String, dynamic> json) {
    return TerritoryClaimedModel(
      status: json['status'] as String? ?? 'claimed',
      message: json['message'] as String? ??
          'You have successfully claimed Marina Beach (North)',
      territoryId: json['territory_id'] as int? ?? 1,
      territoryName:
          json['territory_name'] as String? ?? 'Marina Beach (North)',
      areaKm2: (json['area_km2'] as num?)?.toDouble() ?? 2.4,
      perimeterKm: (json['perimeter_km'] as num?)?.toDouble() ?? 6.2,
      ownerUsername: json['owner_username'] as String? ?? 'adventurer99',
      ownerAvatar: json['owner_avatar'] as String? ?? '',
      shareText: json['share_text'] as String? ??
          'I just claimed Marina Beach (North) on Run to Claim!',
    );
  }
}

class TerritoryDetailModel {
  final int id;
  final String name;
  final double areaKm2;
  final double perimeterKm;
  final String claimedOn;
  final String ownerId;
  final String ownerUsername;
  final String ownerAvatar;
  final String ownerColor;
  final int totalRuns;
  final double totalKm;
  final int daysActive;
  final bool isOwner;

  const TerritoryDetailModel({
    required this.id,
    required this.name,
    required this.areaKm2,
    required this.perimeterKm,
    required this.claimedOn,
    required this.ownerId,
    required this.ownerUsername,
    required this.ownerAvatar,
    required this.ownerColor,
    required this.totalRuns,
    required this.totalKm,
    required this.daysActive,
    required this.isOwner,
  });

  factory TerritoryDetailModel.fromJson(Map<String, dynamic> json) {
    return TerritoryDetailModel(
      id: json['id'] as int? ?? 1,
      name: json['name'] as String? ?? 'Marina Beach (North)',
      areaKm2: (json['area_km2'] as num?)?.toDouble() ?? 2.4,
      perimeterKm: (json['perimeter_km'] as num?)?.toDouble() ?? 6.2,
      claimedOn: json['claimed_on'] as String? ?? 'Nov 10, 2024',
      ownerId: json['owner_id']?.toString() ?? '1',
      ownerUsername: json['owner_username'] as String? ?? 'adventurer99',
      ownerAvatar: json['owner_avatar'] as String? ?? '',
      ownerColor: json['owner_color'] as String? ?? '#00E5FF',
      totalRuns: json['total_runs'] as int? ?? 3,
      totalKm: (json['total_km'] as num?)?.toDouble() ?? 52.0,
      daysActive: json['days_active'] as int? ?? 7,
      isOwner: json['is_owner'] as bool? ?? true,
    );
  }
}

class ClubModel {
  final int id;
  final String name;
  final String description;
  final String avatarUrl;
  final String color;
  final int memberCount;
  final int territoryCount;
  final double totalKm;
  final bool isJoined;

  const ClubModel({
    required this.id,
    required this.name,
    required this.description,
    required this.avatarUrl,
    required this.color,
    required this.memberCount,
    required this.territoryCount,
    required this.totalKm,
    required this.isJoined,
  });

  factory ClubModel.fromJson(Map<String, dynamic> json) {
    return ClubModel(
      id: json['id'] as int? ?? 1,
      name: json['name'] as String? ?? 'Chennai Runners',
      description: json['description'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String? ?? '',
      color: json['color'] as String? ?? '#E91E63',
      memberCount: json['member_count'] as int? ?? 245,
      territoryCount: json['territory_count'] as int? ?? 12,
      totalKm: (json['total_km'] as num?)?.toDouble() ?? 1420.5,
      isJoined: json['is_joined'] as bool? ?? false,
    );
  }
}

class ClubLeaderboardMemberModel {
  final int rank;
  final String userId;
  final String username;
  final String avatarUrl;
  final int territories;
  final double totalKm;
  final bool isCurrentUser;

  const ClubLeaderboardMemberModel({
    required this.rank,
    required this.userId,
    required this.username,
    required this.avatarUrl,
    required this.territories,
    required this.totalKm,
    required this.isCurrentUser,
  });

  factory ClubLeaderboardMemberModel.fromJson(Map<String, dynamic> json) {
    return ClubLeaderboardMemberModel(
      rank: json['rank'] as int? ?? 1,
      userId: json['user_id']?.toString() ?? '',
      username: json['username'] as String? ?? 'runner',
      avatarUrl: json['avatar_url'] as String? ?? '',
      territories: json['territories'] as int? ?? 0,
      totalKm: (json['total_km'] as num?)?.toDouble() ?? 0.0,
      isCurrentUser: json['is_current_user'] as bool? ?? false,
    );
  }
}

class ClubLeaderboardModel {
  final int clubId;
  final String clubName;
  final int totalMembers;
  final int totalTerritories;
  final List<ClubLeaderboardMemberModel> leaderboard;

  const ClubLeaderboardModel({
    required this.clubId,
    required this.clubName,
    required this.totalMembers,
    required this.totalTerritories,
    required this.leaderboard,
  });

  factory ClubLeaderboardModel.fromJson(Map<String, dynamic> json) {
    final list = json['leaderboard'] as List? ?? [];
    return ClubLeaderboardModel(
      clubId: json['club_id'] as int? ?? 1,
      clubName: json['club_name'] as String? ?? 'Chennai Runners',
      totalMembers: json['total_members'] as int? ?? 245,
      totalTerritories: json['total_territories'] as int? ?? 12,
      leaderboard: list
          .map((m) =>
              ClubLeaderboardMemberModel.fromJson(m as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AchievementModel {
  final int id;
  final String title;
  final String description;
  final String badgeIcon;
  final String unlockedAt;

  const AchievementModel({
    required this.id,
    required this.title,
    required this.description,
    required this.badgeIcon,
    required this.unlockedAt,
  });

  factory AchievementModel.fromJson(Map<String, dynamic> json) {
    return AchievementModel(
      id: json['id'] as int? ?? 1,
      title: json['title'] as String? ?? 'Territory Pioneer',
      description:
          json['description'] as String? ?? 'Claimed your very first territory',
      badgeIcon: json['badge_icon'] as String? ?? 'crown',
      unlockedAt: json['unlocked_at'] as String? ?? '2026-10-10',
    );
  }
}
