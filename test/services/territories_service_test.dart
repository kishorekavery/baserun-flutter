import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/api/api_client.dart';
import 'package:run_to_claim/models/challenge_request.dart';
import 'package:run_to_claim/models/claim_from_run_request.dart';
import 'package:run_to_claim/models/gps_point.dart';
import 'package:run_to_claim/models/run_path.dart';
import 'package:run_to_claim/services/territories_service.dart';

void main() {
  group('TerritoriesService Tests', () {
    test('getNearbyTerritories sends GET /api/v1/territories/nearby with lat/lng/radius', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'latitude': 13.0827,
            'longitude': 80.2707,
            'radius_km': 5.0,
            'total_nearby': 1,
            'territories': [
              {
                'id': 1,
                'name': 'Marina Beach (North)',
                'owner_username': 'adventurer99',
                'color': '#00E5FF',
                'area_km2': 2.4,
                'distance_km': 0.8,
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = TerritoriesService(client: ApiClient(httpClient: mockClient));
      final res = await service.getNearbyTerritories(
        lat: 13.0827,
        lng: 80.2707,
        radiusKm: 5.0,
      );

      expect(capturedUri.path, '/api/v1/territories/nearby');
      expect(capturedUri.queryParameters['lat'], '13.0827');
      expect(capturedUri.queryParameters['lng'], '80.2707');
      expect(capturedUri.queryParameters['radius_km'], '5.0');
      expect(res.territories.length, 1);
      expect(res.territories.first.name, 'Marina Beach (North)');
    });

    test('getHomeMap sends GET /api/v1/map/home with user_id', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'active_runners_nearby': 42,
            'user_territories_count': 1,
            'club_territories_count': 1,
            'unclaimed_territories_count': 8,
            'territories': [
              {
                'id': 1,
                'name': 'Marina Beach (North)',
                'owner_id': '1',
                'owner_username': 'adventurer99',
                'owner_color': '#00E5FF',
                'club_name': 'Chennai Runners',
                'club_color': '#E91E63',
                'area_km2': 2.4,
                'polygon_wkt': 'POLYGON(...)',
                'is_user_territory': true,
                'is_club_territory': false,
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = TerritoriesService(client: ApiClient(httpClient: mockClient));
      final res = await service.getHomeMap(userId: '1');

      expect(capturedUri.path, '/api/v1/map/home');
      expect(capturedUri.queryParameters['user_id'], '1');
      expect(res.activeRunnersNearby, 42);
      expect(res.userTerritoriesCount, 1);
      expect(res.territories.first.isUserTerritory, true);
    });

    test('claimTerritoryFromRun sends POST /api/v1/territories/claim-from-run', () async {
      late Uri capturedUri;
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Territory claimed successfully',
            'territory_id': 1,
            'territory_name': 'Marina Beach (North)',
            'area_km2': 2.4,
            'perimeter_km': 4.38,
            'owner_username': 'adventurer99',
            'owner_avatar': '',
            'polygon_wkt': 'POLYGON(...)',
            'badge_earned': 'Marina Beach Conqueror',
            'share_text': 'I claimed Marina Beach!',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = TerritoriesService(client: ApiClient(httpClient: mockClient));
      final res = await service.claimTerritoryFromRun(const ClaimFromRunRequest(
        activityId: 'act_123',
        territoryName: 'Marina Beach (North)',
      ));

      expect(capturedUri.path, '/api/v1/territories/claim-from-run');
      expect(capturedBody['activity_id'], 'act_123');
      expect(capturedBody['territory_name'], 'Marina Beach (North)');
      expect(res.status, 'success');
      expect(res.territoryId, 1);
    });

    test('getTerritoryDetails sends GET /api/v1/territories/{id}', () async {
      late Uri capturedUri;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'id': 1,
            'name': 'Marina Beach (North)',
            'area_km2': 2.4,
            'perimeter_km': 4.38,
            'claimed_on': 'Nov 10, 2024',
            'owner_id': '1',
            'owner_username': 'adventurer99',
            'owner_avatar': '',
            'owner_color': '#00E5FF',
            'total_runs': 3,
            'total_km': 52.0,
            'days_active': 7,
            'polygon_wkt': 'POLYGON(...)',
            'is_owner': true,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = TerritoriesService(client: ApiClient(httpClient: mockClient));
      final res = await service.getTerritoryDetails(1, currentUserId: '1');

      expect(capturedUri.path, '/api/v1/territories/1');
      expect(capturedUri.queryParameters['current_user_id'], '1');
      expect(res.isOwner, true);
      expect(res.areaKm2, 2.4);
    });

    test('challengeTerritory sends POST /api/v1/territories/{id}/challenge', () async {
      late Uri capturedUri;
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'challenge_id': 'chal_123',
            'territory_id': 1,
            'territory_name': 'Marina Beach (North)',
            'current_owner': 'adventurer99',
            'challenger_id': 'challenger_1',
            'status': 'challenge_active',
            'instructions': 'Run around Marina Beach to claim!',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = TerritoriesService(client: ApiClient(httpClient: mockClient));
      final res = await service.challengeTerritory(1, const ChallengeRequest(
        challengerId: 'challenger_1',
      ));

      expect(capturedUri.path, '/api/v1/territories/1/challenge');
      expect(capturedBody['challenger_id'], 'challenger_1');
      expect(res.challengeId, 'chal_123');
    });

    test('claimBase sends POST /api/v1/bases/claim with points', () async {
      late Uri capturedUri;
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Area claimed successfully',
            'base_id': 10,
            'area': 2500.0,
            'perimeter': 200.0,
            'polygon_wkt': 'POLYGON(...)',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = TerritoriesService(client: ApiClient(httpClient: mockClient));
      final res = await service.claimBase(RunPath(
        userId: '1',
        points: [
          GpsPoint(latitude: 13.0, longitude: 80.0, timestamp: DateTime.now()),
          GpsPoint(latitude: 13.1, longitude: 80.0, timestamp: DateTime.now()),
          GpsPoint(latitude: 13.1, longitude: 80.1, timestamp: DateTime.now()),
          GpsPoint(latitude: 13.0, longitude: 80.1, timestamp: DateTime.now()),
          GpsPoint(latitude: 13.0, longitude: 80.0, timestamp: DateTime.now()),
        ],
      ));

      expect(capturedUri.path, '/api/v1/bases/claim');
      expect(capturedBody['user_id'], '1');
      expect(res.baseId, 10);
    });

    test('getBases sends GET /api/v1/bases with pagination', () async {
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
                'area': 5000.0,
                'perimeter': 400.0,
                'polygon_wkt': 'POLYGON(...)',
                'created_at': '2026-10-18',
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = TerritoriesService(client: ApiClient(httpClient: mockClient));
      final res = await service.getBases(userId: '1', limit: 20, offset: 0);

      expect(capturedUri.path, '/api/v1/bases');
      expect(capturedUri.queryParameters['user_id'], '1');
      expect(capturedUri.queryParameters['limit'], '20');
      expect(capturedUri.queryParameters['offset'], '0');
      expect(res.bases.length, 1);
    });

    test('getBaseById sends GET /api/v1/bases/{id}', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'id': 5,
            'user_id': '1',
            'status': 'active',
            'area': 4000.0,
            'perimeter': 300.0,
            'polygon_wkt': 'POLYGON(...)',
            'created_at': '2026-10-18',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = TerritoriesService(client: ApiClient(httpClient: mockClient));
      final res = await service.getBaseById(5);

      expect(capturedUri.path, '/api/v1/bases/5');
      expect(res.id, 5);
    });
  });
}
