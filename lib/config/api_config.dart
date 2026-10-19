import '../api/api_config.dart' as api_cfg;

class ApiConfig {
  ApiConfig._();

  // FastAPI base URL (dynamically resolves from .env or ApiConfig)
  static String get baseUrl => api_cfg.ApiConfig.baseUrl;


  // Screen 1: App Config & Splash
  static const String appConfigPath = '/api/v1/app/config';

  // Screen 2 & 3: Auth endpoints
  static const String loginPath = '/auth/login';
  static const String registerPath = '/auth/register';
  static const String checkUsernamePath = '/auth/check-username';
  static const String socialLoginPath = '/auth/social-login';

  // Screen 4: Identity & Color Palette
  static const String identityPath = '/users/identity';
  static const String colorPalettePath = '/api/v1/app/color-palette';

  // Screen 5: Nearby Territories
  static const String nearbyTerritoriesPath = '/api/v1/territories/nearby';

  // Screen 6: Home Map & Start Run
  static const String homeMapPath = '/api/v1/map/home';
  static const String startRunPath = '/api/v1/runs/start';

  // Screen 7 & 8: Running & Summary
  static String liveRunPath(String activityId) =>
      '/api/v1/runs/$activityId/live';
  static String pauseRunPath(String activityId) =>
      '/api/v1/runs/$activityId/pause';
  static String resumeRunPath(String activityId) =>
      '/api/v1/runs/$activityId/resume';
  static String finishRunPath(String activityId) =>
      '/api/v1/runs/$activityId/finish';
  static String runSummaryPath(String activityId) =>
      '/api/v1/runs/$activityId/summary';

  // Screen 9 & 10: Territory Claim & Details
  static const String claimTerritoryPath = '/api/v1/territories/claim-from-run';
  static String territoryDetailPath(int territoryId) =>
      '/api/v1/territories/$territoryId';
  static String challengeTerritoryPath(int territoryId) =>
      '/api/v1/territories/$territoryId/challenge';

  // Screen 11: Clubs & Leaderboard
  static const String clubsPath = '/api/v1/clubs';
  static String clubLeaderboardPath(int clubId) =>
      '/api/v1/clubs/$clubId/leaderboard';
  static String joinClubPath(int clubId) => '/api/v1/clubs/$clubId/join';

  // Screen 12: Profile & User Data
  static const String profilePath = '/users/me';
  static String userProfilePath(String userId) => '/users/$userId/profile';
  static String userRuns(String userId) => '/users/$userId/runs';
  static String userTerritories(String userId) => '/users/$userId/territories';
  static String userAchievements(String userId) =>
      '/users/$userId/achievements';
}
