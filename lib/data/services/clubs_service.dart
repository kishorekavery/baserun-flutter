import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/base_list_response.dart';
import 'package:run_to_claim/data/models/club_item.dart';
import 'package:run_to_claim/data/models/club_leaderboard_response.dart';
import 'package:run_to_claim/data/models/club_list_response.dart';
import 'package:run_to_claim/data/models/join_club_response.dart';

class ClubsService {
  final ApiClient _client;

  ClubsService({ApiClient? client}) : _client = client ?? ApiClient();

  Future<AuthType> _getAuth() async {
    final token = await _client.tokenStore.getToken();
    return (token != null && token.isNotEmpty)
        ? AuthType.bearer
        : AuthType.none;
  }

  /// Screen 11: Clubs Screen - Discover and My Club tabs
  /// GET /api/v1/clubs?user_id={id}
  /// Auth: None
  Future<ClubListResponse> listClubs({String? userId}) async {
    final params = <String, dynamic>{};
    if (userId != null) params['user_id'] = userId;

    final response = await _client.get(
      '/api/v1/clubs',
      queryParameters: params.isNotEmpty ? params : null,
      auth: AuthType.optional,
    );
    return ClubListResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 11: Get single club card details
  /// GET /api/v1/clubs/{club_id}
  /// Auth: None
  Future<ClubItem> getClubDetails(int clubId) async {
    final response = await _client.get('/api/v1/clubs/$clubId');
    return ClubItem.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 11: Join club button
  /// POST /api/v1/clubs/{club_id}/join
  /// Auth: Bearer Token
  Future<JoinClubResponse> joinClub(int clubId, {String? userId}) async {
    final params = <String, dynamic>{};
    if (userId != null) params['user_id'] = userId;

    final auth = await _getAuth();
    final response = await _client.post(
      '/api/v1/clubs/$clubId/join',
      queryParameters: params.isNotEmpty ? params : null,
      auth: auth,
    );
    return JoinClubResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 11: Leave club ("Solo Rogue")
  /// POST /api/v1/clubs/{club_id}/leave
  /// Auth: Bearer Token
  Future<JoinClubResponse> leaveClub(int clubId) async {
    final response = await _client.post(
      '/api/v1/clubs/$clubId/leave',
      auth: AuthType.bearer,
    );
    return JoinClubResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 11: Club Leaderboard (Top contributors)
  /// GET /api/v1/clubs/{club_id}/leaderboard?current_user_id={id}
  /// Auth: None
  Future<ClubLeaderboardResponse> getClubLeaderboard(
    int clubId, {
    String? currentUserId,
  }) async {
    final params = <String, dynamic>{};
    if (currentUserId != null) params['current_user_id'] = currentUserId;

    final response = await _client.get(
      '/api/v1/clubs/$clubId/leaderboard',
      queryParameters: params.isNotEmpty ? params : null,
      auth: AuthType.optional,
    );
    return ClubLeaderboardResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 11: Club territories tab
  /// GET /api/v1/clubs/{club_id}/territories
  /// Auth: None
  Future<BaseListResponse> getClubTerritories(int clubId) async {
    final response = await _client.get('/api/v1/clubs/$clubId/territories');
    return BaseListResponse.fromJson(response as Map<String, dynamic>);
  }
}
