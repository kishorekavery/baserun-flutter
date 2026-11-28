import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/notifications_response.dart';

/// In-app notification feed. Contract: `notifications_api.md`.
class NotificationsService {
  final ApiClient _client;

  NotificationsService({ApiClient? client}) : _client = client ?? ApiClient();

  /// GET /api/v1/notifications?limit={n}&cursor={c} — newest first.
  Future<NotificationsResponse> list({String? cursor, int limit = 30}) async {
    final response = await _client.get(
      '/api/v1/notifications',
      queryParameters: {'limit': limit, if (cursor != null) 'cursor': cursor},
      auth: AuthType.bearer,
    );
    return NotificationsResponse.fromJson(response as Map<String, dynamic>);
  }

  /// GET /api/v1/notifications/unread-count — cheap, polled for the badge.
  Future<int> unreadCount() async {
    final response = await _client.get(
      '/api/v1/notifications/unread-count',
      auth: AuthType.bearer,
    );
    return ((response as Map<String, dynamic>)['unread_count'] as num?)
            ?.toInt() ??
        0;
  }

  /// POST /api/v1/notifications/{id}/read
  Future<void> markRead(int id) =>
      _client.post('/api/v1/notifications/$id/read', auth: AuthType.bearer);

  /// POST /api/v1/notifications/read-all
  Future<void> markAllRead() =>
      _client.post('/api/v1/notifications/read-all', auth: AuthType.bearer);
}
