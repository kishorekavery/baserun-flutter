import '../config/api_config.dart';
import '../models/app_models.dart';
import 'api_client.dart';

class BaseRunService {
  BaseRunService({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  // Screen 1: Splash / Brand Config
  Future<AppConfigModel> getAppConfig() async {
    try {
      final res = await _api.get(ApiConfig.appConfigPath);
      return AppConfigModel.fromJson(res);
    } catch (_) {
      return const AppConfigModel(
        appName: 'Run to Claim',
        tagline: 'YOUR RUN. YOUR TERRITORY. A BIGGER WORLD.',
        version: '1.0.0',
        activeSeason: 'Season 1: Coastal Turf Wars',
        welcomeQuote: 'Run. Explore. Claim. Belong.',
      );
    }
  }

  // Screen 5: Nearby Territories
  Future<List<Map<String, dynamic>>> getNearbyTerritories({
    double lat = 13.0827,
    double lng = 80.2707,
    double radiusKm = 5.0,
  }) async {
    try {
      final res = await _api.get(
        ApiConfig.nearbyTerritoriesPath,
        queryParameters: {
          'lat': lat,
          'lng': lng,
          'radius_km': radiusKm,
        },
      );
      final list = res['territories'] as List? ?? [];
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [
        {
          'id': 1,
          'name': 'Marina Beach (North)',
          'owner_username': 'adventurer99',
          'color': '#00E5FF',
          'area_km2': 2.4,
          'distance_km': 1.2,
        },
        {
          'id': 2,
          'name': 'Anna Nagar Central',
          'owner_username': 'runvicky',
          'color': '#E91E63',
          'area_km2': 3.1,
          'distance_km': 2.5,
        },
      ];
    }
  }

  // Screen 6: Home Map
  Future<HomeMapModel> getHomeMap() async {
    try {
      final res = await _api.get(ApiConfig.homeMapPath);
      return HomeMapModel.fromJson(res);
    } catch (_) {
      return const HomeMapModel(
        activeRunnersNearby: 42,
        userTerritoriesCount: 1,
        clubTerritoriesCount: 1,
        unclaimedTerritoriesCount: 8,
        territories: [
          HomeMapTerritoryModel(
            id: 1,
            name: 'Marina Beach (North)',
            ownerId: '1',
            ownerUsername: 'adventurer99',
            ownerColor: '#00E5FF',
            clubName: 'Chennai Runners',
            clubColor: '#E91E63',
            areaKm2: 2.4,
            polygonWkt: '',
            isUserTerritory: true,
            isClubTerritory: false,
          ),
          HomeMapTerritoryModel(
            id: 2,
            name: 'Anna Nagar Central',
            ownerId: '99',
            ownerUsername: 'runvicky',
            ownerColor: '#E91E63',
            clubName: 'Anna Nagar Runners',
            clubColor: '#FF9800',
            areaKm2: 3.1,
            polygonWkt: '',
            isUserTerritory: false,
            isClubTerritory: true,
          ),
          HomeMapTerritoryModel(
            id: 3,
            name: 'Marina Striders Coast',
            ownerId: '102',
            ownerUsername: 'priya_r',
            ownerColor: '#00B0FF',
            clubName: 'Marina Striders',
            clubColor: '#00B0FF',
            areaKm2: 2.8,
            polygonWkt: '',
            isUserTerritory: false,
            isClubTerritory: true,
          ),
          HomeMapTerritoryModel(
            id: 4,
            name: 'Beach Crew Point',
            ownerId: '104',
            ownerUsername: 'meena.run',
            ownerColor: '#FF9100',
            clubName: 'Beach Crew',
            clubColor: '#FF9100',
            areaKm2: 1.9,
            polygonWkt: '',
            isUserTerritory: false,
            isClubTerritory: false,
          ),
        ],
      );
    }
  }

  // Screen 6 -> 7: Start Run
  Future<StartRunResponseModel> startRun({String title = 'City Run'}) async {
    try {
      final res = await _api.post(
        ApiConfig.startRunPath,
        body: {'user_id': '1', 'title': title},
        authenticated: true,
      );
      return StartRunResponseModel.fromJson(res);
    } catch (_) {
      return StartRunResponseModel(
        activityId: 'act_${DateTime.now().millisecondsSinceEpoch}',
        userId: '1',
        title: title,
        status: 'running',
        startTime: DateTime.now().toIso8601String(),
        message: 'Run started successfully',
      );
    }
  }

  // Screen 7: Live Run Stats
  Future<LiveRunStatsModel> getLiveRunStats(String activityId) async {
    try {
      final res = await _api.get(ApiConfig.liveRunPath(activityId));
      return LiveRunStatsModel.fromJson(res);
    } catch (_) {
      return LiveRunStatsModel(
        activityId: activityId,
        status: 'running',
        distanceKm: 5.21,
        durationSeconds: 1938,
        durationFormatted: '32:18',
        paceFormatted: "6'11\" /km",
        currentSpeedKmh: 9.7,
        pointsCount: 42,
      );
    }
  }

  // Screen 7 -> 8: Finish Run
  Future<RunSummaryModel> finishRun(String activityId) async {
    try {
      final res = await _api.post(
        ApiConfig.finishRunPath(activityId),
        body: {'steps': 6982, 'calories': 412, 'elevation_gain_m': 12.0},
        authenticated: true,
      );
      return RunSummaryModel.fromJson(res);
    } catch (_) {
      return RunSummaryModel(
        activityId: activityId,
        userId: '1',
        title: 'Marina Beach Loop',
        status: 'finished',
        dateFormatted: 'Nov 10, 2024 • 6:42 AM',
        distanceKm: 5.21,
        durationFormatted: '32:18',
        paceFormatted: "6'11\" /km",
        steps: 6982,
        calories: 412,
        avgSpeedKmh: 9.7,
        elevationGainM: 12.0,
        canClaimTerritory: true,
      );
    }
  }

  // Screen 8 -> 9: Claim Territory
  Future<TerritoryClaimedModel> claimTerritory({
    required String activityId,
    String? territoryName,
  }) async {
    try {
      final res = await _api.post(
        ApiConfig.claimTerritoryPath,
        body: {
          'activity_id': activityId,
          if (territoryName != null) 'territory_name': territoryName,
        },
        authenticated: true,
      );
      return TerritoryClaimedModel.fromJson(res);
    } catch (_) {
      return const TerritoryClaimedModel(
        status: 'claimed',
        message: 'You have successfully claimed Marina Beach (North)',
        territoryId: 1,
        territoryName: 'Marina Beach (North)',
        areaKm2: 2.4,
        perimeterKm: 6.2,
        ownerUsername: 'adventurer99',
        ownerAvatar: '',
        shareText: 'I just claimed Marina Beach (North) on Run to Claim!',
      );
    }
  }

  // Screen 10: Territory Detail
  Future<TerritoryDetailModel> getTerritoryDetail(int territoryId) async {
    try {
      final res = await _api.get(ApiConfig.territoryDetailPath(territoryId));
      return TerritoryDetailModel.fromJson(res);
    } catch (_) {
      return const TerritoryDetailModel(
        id: 1,
        name: 'Marina Beach (North)',
        areaKm2: 2.4,
        perimeterKm: 6.2,
        claimedOn: 'Nov 10, 2024',
        ownerId: '1',
        ownerUsername: 'adventurer99',
        ownerAvatar: '',
        ownerColor: '#00E5FF',
        totalRuns: 3,
        totalKm: 52.0,
        daysActive: 7,
        isOwner: true,
      );
    }
  }

  // Screen 11: Clubs
  Future<List<ClubModel>> getClubs() async {
    try {
      final res = await _api.get(ApiConfig.clubsPath);
      final list = res['clubs'] as List? ?? [];
      return list
          .map((c) => ClubModel.fromJson(c as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [
        ClubModel(
          id: 1,
          name: 'Chennai Runners',
          description:
              'A community of runners exploring and claiming Chennai, one run at a time.',
          avatarUrl: '',
          color: '#E91E63',
          memberCount: 245,
          territoryCount: 12,
          totalKm: 1420.5,
          isJoined: true,
        ),
        ClubModel(
          id: 3,
          name: 'Marina Striders',
          description:
              'Coastal runners patrolling the beaches from Lighthouse to Napier Bridge.',
          avatarUrl: '',
          color: '#2196F3',
          memberCount: 180,
          territoryCount: 8,
          totalKm: 1150.2,
          isJoined: false,
        ),
      ];
    }
  }

  // Screen 11: Club Leaderboard
  Future<ClubLeaderboardModel> getClubLeaderboard(int clubId) async {
    try {
      final res = await _api.get(ApiConfig.clubLeaderboardPath(clubId));
      return ClubLeaderboardModel.fromJson(res);
    } catch (_) {
      return const ClubLeaderboardModel(
        clubId: 1,
        clubName: 'Chennai Runners',
        totalMembers: 245,
        totalTerritories: 12,
        leaderboard: [
          ClubLeaderboardMemberModel(
            rank: 1,
            userId: '101',
            username: 'runvicky',
            avatarUrl: '',
            territories: 8,
            totalKm: 120.4,
            isCurrentUser: false,
          ),
          ClubLeaderboardMemberModel(
            rank: 2,
            userId: '102',
            username: 'priya_r',
            avatarUrl: '',
            territories: 6,
            totalKm: 98.7,
            isCurrentUser: false,
          ),
          ClubLeaderboardMemberModel(
            rank: 3,
            userId: '1',
            username: 'adventurer99',
            avatarUrl: '',
            territories: 5,
            totalKm: 76.2,
            isCurrentUser: true,
          ),
          ClubLeaderboardMemberModel(
            rank: 4,
            userId: '103',
            username: 'karthik',
            avatarUrl: '',
            territories: 4,
            totalKm: 62.1,
            isCurrentUser: false,
          ),
          ClubLeaderboardMemberModel(
            rank: 5,
            userId: '104',
            username: 'meena.run',
            avatarUrl: '',
            territories: 4,
            totalKm: 58.3,
            isCurrentUser: false,
          ),
        ],
      );
    }
  }

  // Screen 12: Achievements
  Future<List<AchievementModel>> getUserAchievements(String userId) async {
    try {
      final res = await _api.get(ApiConfig.userAchievements(userId));
      final list = res['achievements'] as List? ?? [];
      return list
          .map((a) => AchievementModel.fromJson(a as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [
        AchievementModel(
          id: 1,
          title: 'First Territory',
          description: 'Claimed your very first base',
          badgeIcon: 'crown',
          unlockedAt: '2026-10-10',
        ),
        AchievementModel(
          id: 2,
          title: 'Marina Explorer',
          description: 'Patrolled over 10 KM around Marina Beach',
          badgeIcon: 'compass',
          unlockedAt: '2026-10-12',
        ),
        AchievementModel(
          id: 3,
          title: 'Club Hero',
          description: 'Contributed 5 territories to your running club',
          badgeIcon: 'shield',
          unlockedAt: '2026-10-14',
        ),
      ];
    }
  }
}
