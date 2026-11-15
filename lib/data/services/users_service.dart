import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/achievements_response.dart';
import 'package:run_to_claim/data/models/base_list_response.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/models/identity_response.dart';
import 'package:run_to_claim/data/models/run_history_response.dart';
import 'package:run_to_claim/data/models/update_identity_request.dart';

class UsersService {
  final ApiClient _client;

  UsersService({ApiClient? client}) : _client = client ?? ApiClient();

  Future<AuthType> _getAuth() async {
    final token = await _client.tokenStore.getToken();
    return (token != null && token.isNotEmpty)
        ? AuthType.bearer
        : AuthType.none;
  }

  /// Screen 12: Profile - Current logged-in user profile
  /// GET /users/me
  /// Auth: Bearer Token
  Future<FullUserProfileResponse> getCurrentUserProfile() async {
    final response = await _client.get(
      '/users/me',
      auth: AuthType.bearer,
    );
    return FullUserProfileResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 4 & Profile Settings: Update Identity
  /// PUT /users/identity
  /// Auth: Bearer Token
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

  /// Screen 12: Profile - View runner profile by User ID
  /// GET /users/{user_id}/profile
  Future<FullUserProfileResponse> getUserProfileById(String userId) async {
    final encodedId = Uri.encodeComponent(userId);
    final response = await _client.get('/users/$encodedId/profile');
    return FullUserProfileResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 12: My Runs History
  /// GET /users/{user_id}/runs
  /// Auth: Bearer Token
  Future<RunHistoryResponse> getUserRuns(
    String userId, {
    int? limit,
    int? offset,
  }) async {
    final encodedId = Uri.encodeComponent(userId);
    final auth = await _getAuth();
    final response = await _client.get(
      '/users/$encodedId/runs',
      queryParameters: {
        if (limit != null) 'limit': limit,
        if (offset != null) 'offset': offset,
      },
      auth: auth,
    );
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
  /// Auth: Bearer Token
  Future<AchievementsResponse> getUserAchievements(String userId) async {
    final encodedId = Uri.encodeComponent(userId);
    final auth = await _getAuth();
    final response = await _client.get(
      '/users/$encodedId/achievements',
      auth: auth,
    );
    return AchievementsResponse.fromJson(response as Map<String, dynamic>);
  }
}
