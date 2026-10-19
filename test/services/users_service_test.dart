import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/api/api_client.dart';
import 'package:run_to_claim/api/api_config.dart';
import 'package:run_to_claim/models/update_identity_request.dart';
import 'package:run_to_claim/services/users_service.dart';

void main() {
  group('UsersService Tests', () {
    test('getCurrentUserProfile attaches Bearer token and returns profile', () async {
      late Map<String, String> capturedHeaders;
      late Uri capturedUri;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedHeaders = request.headers;
        return http.Response(
          jsonEncode({
            'id': 1,
            'username': 'adventurer99',
            'email': 'adventurer@example.com',
            'first_name': 'Alex',
            'last_name': 'Runner',
            'avatar_url': 'https://example.com/avatar.jpg',
            'city': 'Chennai, India',
            'territory_color': '#00E5FF',
            'total_territories': 5,
            'total_km': 76.2,
            'total_runs': 12,
            'club_id': 1,
            'club_name': 'Chennai Runners',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final tokenStore = InMemoryTokenStore('test_bearer_token');
      final client = ApiClient(httpClient: mockClient, tokenStore: tokenStore);
      final service = UsersService(client: client);

      final profile = await service.getCurrentUserProfile();

      expect(capturedUri.path, '/users/me');
      expect(capturedHeaders['Authorization'], 'Bearer test_bearer_token');
      expect(profile.username, 'adventurer99');
      expect(profile.totalTerritories, 5);
      expect(profile.totalKm, 76.2);
    });

    test('getCurrentUserProfile throws 401 ApiException when no token is present', () async {
      final mockClient = MockClient((request) async {
        return http.Response('OK', 200);
      });

      // TokenStore with null token
      final tokenStore = InMemoryTokenStore(null);
      final client = ApiClient(httpClient: mockClient, tokenStore: tokenStore);
      final service = UsersService(client: client);

      expect(
        () => service.getCurrentUserProfile(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
    });

    test('updateIdentity validates hex color format before sending request', () async {
      final mockClient = MockClient((request) async {
        return http.Response('OK', 200);
      });

      final tokenStore = InMemoryTokenStore('valid_token');
      final service = UsersService(client: ApiClient(httpClient: mockClient, tokenStore: tokenStore));

      // Invalid color format (missing #)
      expect(
        () => service.updateIdentity(const UpdateIdentityRequest(
          username: 'runner1',
          territoryColor: '00E5FF',
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'validation_error')),
      );

      // Invalid color format (named string)
      expect(
        () => service.updateIdentity(const UpdateIdentityRequest(
          username: 'runner1',
          territoryColor: 'cyan',
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'validation_error')),
      );
    });

    test('updateIdentity sends valid #RRGGBB payload with Bearer token', () async {
      late Map<String, dynamic> capturedBody;
      late Map<String, String> capturedHeaders;

      final mockClient = MockClient((request) async {
        capturedHeaders = request.headers;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'user_id': '1',
            'username': 'speedy',
            'territory_color': '#76FF03',
            'avatar_url': 'https://example.com/speedy.jpg',
            'message': 'Identity updated successfully',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final tokenStore = InMemoryTokenStore('valid_token');
      final service = UsersService(client: ApiClient(httpClient: mockClient, tokenStore: tokenStore));

      final res = await service.updateIdentity(const UpdateIdentityRequest(
        username: 'speedy',
        territoryColor: '#76FF03',
        avatarUrl: 'https://example.com/speedy.jpg',
      ));

      expect(capturedHeaders['Authorization'], 'Bearer valid_token');
      expect(capturedBody['username'], 'speedy');
      expect(capturedBody['territory_color'], '#76FF03');
      expect(res.territoryColor, '#76FF03');
    });

    test('getMyFullProfile sends GET /users/profile with Bearer token', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'id': 1,
            'username': 'adventurer99',
            'email': 'adventurer@example.com',
            'first_name': 'Alex',
            'avatar_url': '',
            'city': 'Chennai',
            'territory_color': '#00E5FF',
            'total_territories': 2,
            'total_km': 15.0,
            'total_runs': 3,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final tokenStore = InMemoryTokenStore('valid_token');
      final service = UsersService(client: ApiClient(httpClient: mockClient, tokenStore: tokenStore));
      final res = await service.getMyFullProfile();

      expect(capturedUri.path, '/users/profile');
      expect(res.username, 'adventurer99');
    });

    test('getUserProfileById sends GET /users/{userId}/profile', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'id': 42,
            'username': 'runner42',
            'email': 'runner42@example.com',
            'first_name': 'Runner',
            'avatar_url': '',
            'city': 'Chennai',
            'territory_color': '#FF9100',
            'total_territories': 3,
            'total_km': 25.0,
            'total_runs': 5,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = UsersService(client: ApiClient(httpClient: mockClient));
      final res = await service.getUserProfileById('42');

      expect(capturedUri.path, '/users/42/profile');
      expect(res.id, 42);
    });

    test('getUserRuns sends GET /users/{userId}/runs', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'user_id': '1',
            'total_runs': 1,
            'runs': [
              {
                'id': 10,
                'activity_id': 'act_10',
                'title': 'Morning Marina Loop',
                'date': '2026-10-18T06:00:00Z',
                'distance_km': 5.2,
                'duration': '32:18',
                'pace': "6'11\"",
                'calories': 412,
                'status': 'completed',
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = UsersService(client: ApiClient(httpClient: mockClient));
      final res = await service.getUserRuns('1');

      expect(capturedUri.path, '/users/1/runs');
      expect(res.runs.length, 1);
      expect(res.runs.first.title, 'Morning Marina Loop');
    });

    test('getUserTerritories sends GET /users/{userId}/territories', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'total': 1,
            'bases': [
              {
                'id': 1,
                'user_id': '1',
                'status': 'active',
                'area': 24000.0,
                'perimeter': 800.0,
                'polygon_wkt': 'POLYGON(...)',
                'created_at': '2026-10-15',
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = UsersService(client: ApiClient(httpClient: mockClient));
      final res = await service.getUserTerritories('1');

      expect(capturedUri.path, '/users/1/territories');
      expect(res.bases.length, 1);
    });

    test('getUserAchievements sends GET /users/{userId}/achievements', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'user_id': '1',
            'total_badges': 1,
            'achievements': [
              {
                'id': 1,
                'title': 'First Territory',
                'description': 'Claimed your first base',
                'badge_icon': 'crown',
                'unlocked_at': '2026-10-10',
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = UsersService(client: ApiClient(httpClient: mockClient));
      final res = await service.getUserAchievements('1');

      expect(capturedUri.path, '/users/1/achievements');
      expect(res.achievements.first.title, 'First Territory');
    });

    test('getUserStats sends GET /api/v1/bases/user/{userId}/stats', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'user_id': '1',
            'total_bases': 5,
            'total_area_sq_meters': 120000.5,
            'total_perimeter_meters': 3450.2,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = UsersService(client: ApiClient(httpClient: mockClient));
      final res = await service.getUserStats('1');

      expect(capturedUri.path, '/api/v1/bases/user/1/stats');
      expect(res.totalBases, 5);
      expect(res.totalAreaSqMeters, 120000.5);
    });
  });
}
