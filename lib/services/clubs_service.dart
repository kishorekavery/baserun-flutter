import '../api/api_client.dart';
import '../models/base_list_response.dart';
import '../models/club_item.dart';
import '../models/club_leaderboard_response.dart';
import '../models/club_list_response.dart';
import '../models/join_club_response.dart';

class ClubsService {
  final ApiClient _client;

  ClubsService({ApiClient? client}) : _client = client ?? ApiClient();

  /// Screen 11: Clubs Screen - Discover and My Club tabs
  /// GET /api/v1/clubs
  Future<ClubListResponse> listClubs({String? userId}) async {
    final params = <String, dynamic>{};
    if (userId != null) params['user_id'] = userId;

    final response = await _client.get(
      '/api/v1/clubs',
      queryParameters: params.isNotEmpty ? params : null,
    );
    return ClubListResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 11: Get single club card details
  /// GET /api/v1/clubs/{club_id}
  Future<ClubItem> getClubDetails(int clubId) async {
    final response = await _client.get('/api/v1/clubs/$clubId');
    return ClubItem.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 11: Join club button
  /// POST /api/v1/clubs/{club_id}/join
  Future<JoinClubResponse> joinClub(int clubId, {String? userId}) async {
    final params = <String, dynamic>{};
    if (userId != null) params['user_id'] = userId;

    final response = await _client.post(
      '/api/v1/clubs/$clubId/join',
      queryParameters: params.isNotEmpty ? params : null,
    );
    return JoinClubResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 11: Club Leaderboard (Top contributors)
  /// GET /api/v1/clubs/{club_id}/leaderboard
  Future<ClubLeaderboardResponse> getClubLeaderboard(
    int clubId, {
    String? currentUserId,
  }) async {
    final params = <String, dynamic>{};
    if (currentUserId != null) params['current_user_id'] = currentUserId;

    final response = await _client.get(
      '/api/v1/clubs/$clubId/leaderboard',
      queryParameters: params.isNotEmpty ? params : null,
    );
    return ClubLeaderboardResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 11: Club territories tab
  /// GET /api/v1/clubs/{club_id}/territories
  Future<BaseListResponse> getClubTerritories(int clubId) async {
    final response = await _client.get('/api/v1/clubs/$clubId/territories');
    return BaseListResponse.fromJson(response as Map<String, dynamic>);
  }
}
