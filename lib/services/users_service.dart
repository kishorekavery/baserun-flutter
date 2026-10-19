import '../api/api_client.dart';
import '../models/achievements_response.dart';
import '../models/base_list_response.dart';
import '../models/full_user_profile_response.dart';
import '../models/identity_response.dart';
import '../models/run_history_response.dart';
import '../models/update_identity_request.dart';
import '../models/user_stats_response.dart';

class UsersService {
  final ApiClient _client;

  UsersService({ApiClient? client}) : _client = client ?? ApiClient();

  /// Screen 12: Profile - Current logged-in user profile
  /// GET /users/me
  Future<FullUserProfileResponse> getCurrentUserProfile() async {
    final response = await _client.get(
      '/users/me',
      auth: AuthType.bearer,
    );
    return FullUserProfileResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 4: Choose Your Identity
  /// PUT /users/identity
  Future<IdentityResponse> updateIdentity(UpdateIdentityRequest request) async {
    // Validation: Validate hex color format (#RRGGBB) on territory_color before sending
    if (request.territoryColor != null && request.territoryColor!.isNotEmpty) {
      final hexRegex = RegExp(r'^#[0-9A-Fa-f]{6}$');
      if (!hexRegex.hasMatch(request.territoryColor!)) {
        throw const ApiException(
          statusCode: 400,
          code: 'validation_error',
          message: 'territory_color must be a valid hex color format (#RRGGBB)',
        );
      }
    }

    final response = await _client.put(
      '/users/identity',
      body: request.toJson(),
      auth: AuthType.bearer,
    );
    return IdentityResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 12: Profile - Full Profile via Bearer Token
  /// GET /users/profile
  Future<FullUserProfileResponse> getMyFullProfile() async {
    final response = await _client.get(
      '/users/profile',
      auth: AuthType.bearer,
    );
    return FullUserProfileResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 12: Profile - View runner profile by User ID
  /// GET /users/{user_id}/profile
  Future<FullUserProfileResponse> getUserProfileById(String userId) async {
    final encodedId = Uri.encodeComponent(userId);
    final response = await _client.get('/users/$encodedId/profile');
    return FullUserProfileResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 12: My Runs History
  /// GET /users/{user_id}/runs
  Future<RunHistoryResponse> getUserRuns(String userId) async {
    final encodedId = Uri.encodeComponent(userId);
    final response = await _client.get('/users/$encodedId/runs');
    return RunHistoryResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 12: My Territories list
  /// GET /users/{user_id}/territories
  Future<BaseListResponse> getUserTerritories(String userId) async {
    final encodedId = Uri.encodeComponent(userId);
    final response = await _client.get('/users/$encodedId/territories');
    return BaseListResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 12: Achievements
  /// GET /users/{user_id}/achievements
  Future<AchievementsResponse> getUserAchievements(String userId) async {
    final encodedId = Uri.encodeComponent(userId);
    final response = await _client.get('/users/$encodedId/achievements');
    return AchievementsResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Aggregated territory stats for a user
  /// GET /api/v1/bases/user/{user_id}/stats
  Future<UserStatsResponse> getUserStats(String userId) async {
    final encodedId = Uri.encodeComponent(userId);
    final response = await _client.get('/api/v1/bases/user/$encodedId/stats');
    return UserStatsResponse.fromJson(response as Map<String, dynamic>);
  }
}
