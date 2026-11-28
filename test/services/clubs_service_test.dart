import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/services/clubs_service.dart';

void main() {
  group('ClubsService Tests', () {
    test('listClubs sends GET /api/v1/clubs and parses clubs list', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'total': 1,
            'clubs': [
              {
                'id': 1,
                'name': 'Chennai Runners',
                'description': 'Exploring Chennai, one run at a time.',
                'avatar_url': '',
                'color': '#E91E63',
                'member_count': 245,
                'territory_count': 12,
                'total_km': 1420.5,
                'is_joined': true,
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = ClubsService(client: ApiClient(httpClient: mockClient));
      final res = await service.listClubs(userId: '1');

      expect(capturedUri.path, '/api/v1/clubs');
      expect(capturedUri.queryParameters['user_id'], '1');
      expect(res.clubs.length, 1);
      expect(res.clubs.first.name, 'Chennai Runners');
      expect(res.clubs.first.isJoined, true);
    });

    test('getClubDetails sends GET /api/v1/clubs/{id}', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'id': 1,
            'name': 'Chennai Runners',
            'description': 'Exploring Chennai',
            'avatar_url': '',
            'color': '#E91E63',
            'member_count': 245,
            'territory_count': 12,
            'total_km': 1420.5,
            'is_joined': true,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = ClubsService(client: ApiClient(httpClient: mockClient));
      final res = await service.getClubDetails(1);

      expect(capturedUri.path, '/api/v1/clubs/1');
      expect(res.id, 1);
      expect(res.name, 'Chennai Runners');
    });

    test('joinClub sends POST /api/v1/clubs/{id}/join with user_id', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Successfully joined Chennai Runners!',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = ClubsService(client: ApiClient(httpClient: mockClient));
      final res = await service.joinClub(1, userId: '42');

      expect(capturedUri.path, '/api/v1/clubs/1/join');
      expect(capturedUri.queryParameters['user_id'], '42');
      expect(res.status, 'success');
    });

    test(
        'getClubLeaderboard sends GET /api/v1/clubs/{id}/leaderboard with current_user_id',
        () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'club_id': 1,
            'club_name': 'Chennai Runners',
            'total_members': 245,
            'total_territories': 12,
            'leaderboard': [
              {
                'rank': 1,
                'user_id': '101',
                'username': 'runvicky',
                'avatar_url': '',
                'territories': 8,
                'total_km': 120.4,
                'is_current_user': false,
              },
              {
                'rank': 2,
                'user_id': '1',
                'username': 'adventurer99',
                'avatar_url': '',
                'territories': 5,
                'total_km': 76.2,
                'is_current_user': true,
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = ClubsService(client: ApiClient(httpClient: mockClient));
      final res = await service.getClubLeaderboard(1, currentUserId: '1');

      expect(capturedUri.path, '/api/v1/clubs/1/leaderboard');
      expect(capturedUri.queryParameters['current_user_id'], '1');
      expect(res.leaderboard.length, 2);
      expect(res.leaderboard.first.username, 'runvicky');
      expect(res.leaderboard[1].isCurrentUser, true);
    });

    test('getClubTerritories sends GET /api/v1/clubs/{id}/territories',
        () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'total': 1,
            'bases': [
              {
                'id': 1,
                'user_id': '101',
                'status': 'active',
                'area': 31000.0,
                'perimeter': 900.0,
                'polygon_wkt': 'POLYGON(...)',
                'created_at': '2026-10-18',
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = ClubsService(client: ApiClient(httpClient: mockClient));
      final res = await service.getClubTerritories(1);

      expect(capturedUri.path, '/api/v1/clubs/1/territories');
      expect(res.bases.length, 1);
    });
  });
}
