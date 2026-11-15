import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/friend_action_response.dart';
import 'package:run_to_claim/data/models/friend_requests_response.dart';
import 'package:run_to_claim/data/models/friends_response.dart';
import 'package:run_to_claim/data/models/runner_search_response.dart';

/// Friends & friend requests. Contract: `friends_api.md`.
/// All endpoints require a Bearer token; identity comes from the token.
class FriendsService {
  final ApiClient _client;

  FriendsService({ApiClient? client}) : _client = client ?? ApiClient();

  /// GET /api/v1/users/search?q={query}&limit={n}
  /// Each result carries `friendship_status` relative to the caller.
  Future<RunnerSearchResponse> searchRunners(String query,
      {int limit = 20}) async {
    final response = await _client.get(
      '/api/v1/users/search',
      queryParameters: {'q': query.trim(), 'limit': limit},
      auth: AuthType.bearer,
    );
    return RunnerSearchResponse.fromJson(response as Map<String, dynamic>);
  }

  /// GET /api/v1/friends
  Future<FriendsResponse> listFriends() async {
    final response =
        await _client.get('/api/v1/friends', auth: AuthType.bearer);
    return FriendsResponse.fromJson(response as Map<String, dynamic>);
  }

  /// GET /api/v1/friends/requests — pending requests, both directions.
  Future<FriendRequestsResponse> listRequests() async {
    final response =
        await _client.get('/api/v1/friends/requests', auth: AuthType.bearer);
    return FriendRequestsResponse.fromJson(response as Map<String, dynamic>);
  }

  /// POST /api/v1/friends/requests
  /// If the other runner already asked you, the server accepts instead and
  /// returns `friendship_status: "friends"`.
  Future<FriendActionResponse> sendRequest(int toUserId) async {
    final response = await _client.post(
      '/api/v1/friends/requests',
      body: {'to_user_id': toUserId},
      auth: AuthType.bearer,
    );
    return FriendActionResponse.fromJson(response as Map<String, dynamic>);
  }

  /// POST /api/v1/friends/requests/{request_id}/accept
  Future<FriendActionResponse> acceptRequest(int requestId) =>
      _action('/api/v1/friends/requests/$requestId/accept');

  /// POST /api/v1/friends/requests/{request_id}/decline
  Future<FriendActionResponse> declineRequest(int requestId) =>
      _action('/api/v1/friends/requests/$requestId/decline');

  /// DELETE /api/v1/friends/requests/{request_id} — sender withdraws it.
  Future<FriendActionResponse> cancelRequest(int requestId) async {
    final response = await _client.delete(
      '/api/v1/friends/requests/$requestId',
      auth: AuthType.bearer,
    );
    return FriendActionResponse.fromJson(response as Map<String, dynamic>);
  }

  /// DELETE /api/v1/friends/{user_id} — unfriend.
  Future<FriendActionResponse> removeFriend(int userId) async {
    final response =
        await _client.delete('/api/v1/friends/$userId', auth: AuthType.bearer);
    return FriendActionResponse.fromJson(response as Map<String, dynamic>);
  }

  Future<FriendActionResponse> _action(String path) async {
    final response = await _client.post(path, auth: AuthType.bearer);
    return FriendActionResponse.fromJson(response as Map<String, dynamic>);
  }
}
