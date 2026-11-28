import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/claim_from_run_request.dart';
import 'package:run_to_claim/data/models/enums.dart';
import 'package:run_to_claim/data/models/finish_run_request.dart';
import 'package:run_to_claim/data/models/gps_point.dart';
import 'package:run_to_claim/data/models/login_request.dart';
import 'package:run_to_claim/data/models/register_request.dart';
import 'package:run_to_claim/data/models/social_login_request.dart';
import 'package:run_to_claim/data/models/start_run_request.dart';
import 'package:run_to_claim/data/models/update_identity_request.dart';
import 'package:run_to_claim/data/services/app_info_service.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/clubs_service.dart';
import 'package:run_to_claim/data/services/runs_service.dart';
import 'package:run_to_claim/data/services/territories_service.dart';
import 'package:run_to_claim/data/services/users_service.dart';

void main() {
  group('Full API Specification Integration Tests', () {
    const testToken = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.test_token';

    setUp(() {
      ApiConfig.reset();
    });

    tearDown(() {
      ApiConfig.reset();
    });

    // 1. Onboarding & App Info
    test('1. GET /api/v1/app/config and GET /api/v1/app/color-palette',
        () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/app/config') {
          return http.Response(
            jsonEncode({
              'app_name': 'BASER',
              'tagline': 'YOUR RUN. YOUR TERRITORY. A BIGGER WORLD.',
              'version': '1.0.0',
              'active_season': 'Season 1: Coastal Turf Wars',
              'welcome_quote': 'Run. Explore. Claim. Belong.'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/app/color-palette') {
          return http.Response(
            jsonEncode({
              'colors': [
                {'name': 'Neon Cyan', 'hex': '#00E5FF'},
                {'name': 'Electric Magenta', 'hex': '#E91E63'},
                {'name': 'Solar Orange', 'hex': '#FF9100'},
                {'name': 'Volt Lime', 'hex': '#76FF03'}
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final service = AppInfoService(client: ApiClient(httpClient: mockClient));
      final config = await service.getAppConfig();
      expect(config.appName, 'BASER');
      expect(config.activeSeason, 'Season 1: Coastal Turf Wars');

      final palette = await service.getColorPalette();
      expect(palette.colors.length, 4);
      expect(palette.colors.first.hex, '#00E5FF');
    });

    // 2. Authentication & Identity
    test(
        '2. Register, Login, Social Login, Username Check, and Logout with Bearer Auth',
        () async {
      final capturedHeaders = <String, Map<String, String>>{};

      final mockClient = MockClient((request) async {
        capturedHeaders[request.url.path] = request.headers;

        if (request.url.path == '/api/v1/bases/register') {
          return http.Response(
            jsonEncode({
              'access_token': testToken,
              'token_type': 'bearer',
              'session_id': 'sess_uuid_123',
              'expires_in': 86400,
              'expires_at': '2026-10-22T14:30:00Z'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/bases/login') {
          return http.Response(
            jsonEncode({
              'access_token': testToken,
              'token_type': 'bearer',
              'session_id': 'sess_uuid_123',
              'expires_in': 86400,
              'expires_at': '2026-10-22T14:30:00Z'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/auth/social-login') {
          return http.Response(
            jsonEncode({
              'access_token': testToken,
              'token_type': 'bearer',
              'session_id': 'sess_uuid_social',
              'expires_in': 86400,
              'expires_at': '2026-10-22T14:30:00Z'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/auth/check-username') {
          return http.Response(
            jsonEncode({
              'username': 'runner1',
              'available': true,
              'message': 'Username is available'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/auth/logout') {
          return http.Response(
            jsonEncode(
                {'status': 'success', 'message': 'Successfully logged out'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final tokenStore = InMemoryTokenStore();
      ApiConfig.setTokenStore(tokenStore);
      final client = ApiClient(httpClient: mockClient, tokenStore: tokenStore);
      final auth = AuthService(client: client);

      // Register
      final regRes = await auth.register(const RegisterRequest(
        username: 'runner1',
        email: 'runner1@example.com',
        password: 'Password123!',
        firstName: 'Arun',
        lastName: 'Kumar',
      ));
      expect(regRes.accessToken, testToken);
      expect(regRes.sessionId, 'sess_uuid_123');
      expect(regRes.expiresIn, 86400);

      // Login
      final loginRes = await auth.login(const LoginRequest(
        username: 'runner1',
        password: 'Password123!',
      ));
      expect(loginRes.accessToken, testToken);
      expect(loginRes.sessionId, 'sess_uuid_123');

      // Social Login
      final socialRes = await auth.socialLogin(const SocialLoginRequest(
        provider: SocialProvider.google,
        token: 'google_token',
        email: 'runner@gmail.com',
        name: 'Arun Kumar',
      ));
      expect(socialRes.accessToken, testToken);

      // Check Username
      final userCheck = await auth.checkUsername('runner1');
      expect(userCheck.available, true);

      // Logout with Bearer
      await auth.logout();
      expect(capturedHeaders['/auth/logout']?['Authorization'],
          'Bearer $testToken');
      expect(await ApiConfig.getToken(), isNull);
    });

    // 3. Maps & Location
    test('3. GET /api/v1/territories/nearby and GET /api/v1/map/home',
        () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/territories/nearby') {
          expect(request.url.queryParameters['lat'], '13.0827');
          expect(request.url.queryParameters['lng'], '80.2707');
          expect(request.url.queryParameters['radius_km'], '5.0');
          return http.Response(
            jsonEncode({
              'latitude': 13.0827,
              'longitude': 80.2707,
              'radius_km': 5.0,
              'total_nearby': 2,
              'territories': [
                {
                  'id': 1,
                  'name': 'Marina Beach (North)',
                  'owner_username': 'adventurer99',
                  'color': '#00E5FF',
                  'area_km2': 2.4,
                  'distance_km': 0.45
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/map/home') {
          return http.Response(
            jsonEncode({
              'active_runners_nearby': 3,
              'user_territories_count': 2,
              'club_territories_count': 5,
              'unclaimed_territories_count': 0,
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
                  'polygon_wkt': 'POLYGON ((80.2707 13.0827, ...))',
                  'is_user_territory': true,
                  'is_club_territory': false
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final service =
          TerritoriesService(client: ApiClient(httpClient: mockClient));
      final nearby = await service.getNearbyTerritories(
        lat: 13.0827,
        lng: 80.2707,
        radiusKm: 5.0,
      );
      expect(nearby.totalNearby, 2);
      expect(nearby.territories.first.distanceKm, 0.45);

      final homeMap =
          await service.getHomeMap(userId: '1', lat: 13.0827, lng: 80.2707);
      expect(homeMap.activeRunnersNearby, 3);
      expect(homeMap.territories.first.isUserTerritory, true);
    });

    // 4. Live Running & Telemetry
    test(
        '4. Full run lifecycle (start, telemetry, live, path, pause, resume, finish, summary)',
        () async {
      final tokenStore = InMemoryTokenStore(testToken);
      ApiConfig.setTokenStore(tokenStore);

      final capturedHeaders = <String, Map<String, String>>{};

      final mockClient = MockClient((request) async {
        capturedHeaders[request.url.path] = request.headers;

        if (request.url.path == '/api/v1/runs/start') {
          return http.Response(
            jsonEncode({
              'activity_id': '4b68e9d3-6311-4f18-bb5e-a61250cf16e8',
              'user_id': '1',
              'title': 'Marina Beach Morning Loop',
              'status': 'in_progress',
              'start_time': '2026-10-21T06:00:00Z',
              'message': 'Run session started successfully'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/runs/4b68e9d3/telemetry') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'message': 'telemetry recorded',
              'saved_points': 1,
              'total_received': 1
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/runs/4b68e9d3/live') {
          return http.Response(
            jsonEncode({
              'activity_id': '4b68e9d3',
              'status': 'in_progress',
              'distance_km': 3.42,
              'duration_seconds': 1240,
              'duration_formatted': '20:40',
              'pace_formatted': "6'02\"",
              'current_speed_kmh': 10.1,
              'points_count': 85,
              'current_latitude': 13.0845,
              'current_longitude': 80.2718,
              'recent_points': [
                {
                  'latitude': 13.0842,
                  'longitude': 80.2715,
                  'speed': 2.8,
                  'timestamp': '2026-10-21T06:20:00Z'
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/runs/4b68e9d3/path') {
          return http.Response(
            jsonEncode({
              'activity_id': '4b68e9d3',
              'total_points': 85,
              'path': [
                {
                  'latitude': 13.0827,
                  'longitude': 80.2707,
                  'altitude': 10.5,
                  'speed': 3.2,
                  'timestamp': '2026-10-21T06:01:00Z'
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/runs/4b68e9d3/pause') {
          return http.Response(
            jsonEncode({
              'activity_id': '4b68e9d3',
              'status': 'paused',
              'message': 'Run paused'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/runs/4b68e9d3/resume') {
          return http.Response(
            jsonEncode({
              'activity_id': '4b68e9d3',
              'status': 'in_progress',
              'message': 'Run resumed'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/runs/4b68e9d3/finish') {
          return http.Response(
            jsonEncode({
              'activity_id': '4b68e9d3',
              'user_id': '1',
              'title': 'Marina Beach Morning Loop',
              'status': 'completed',
              'date_formatted': 'Oct 21, 2026 - 06:00 AM',
              'distance_km': 3.42,
              'duration_formatted': '20:40',
              'pace_formatted': "6'02\"",
              'steps': 4520,
              'calories': 280,
              'avg_speed_kmh': 9.9,
              'elevation_gain_m': 8.5,
              'can_claim_territory': true,
              'polygon_wkt': 'POLYGON ((80.2707 13.0827, ...))'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/runs/4b68e9d3/summary') {
          return http.Response(
            jsonEncode({
              'activity_id': '4b68e9d3',
              'user_id': '1',
              'title': 'Marina Beach Morning Loop',
              'status': 'completed',
              'date_formatted': 'Oct 21, 2026 - 06:00 AM',
              'distance_km': 3.42,
              'duration_formatted': '20:40',
              'pace_formatted': "6'02\"",
              'steps': 4520,
              'calories': 280,
              'avg_speed_kmh': 9.9,
              'elevation_gain_m': 8.5,
              'can_claim_territory': true,
              'polygon_wkt': 'POLYGON ((80.2707 13.0827, ...))'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final client = ApiClient(httpClient: mockClient, tokenStore: tokenStore);
      final service = RunsService(client: client);

      // Start run with Bearer Auth
      final startRes = await service
          .startRun(const StartRunRequest(title: 'Marina Beach Morning Loop'));
      expect(startRes.activityId, '4b68e9d3-6311-4f18-bb5e-a61250cf16e8');
      expect(capturedHeaders['/api/v1/runs/start']?['Authorization'],
          'Bearer $testToken');

      // Telemetry buffer with Bearer Auth
      final telemetryRes = await service.postTelemetry(
        activityId: '4b68e9d3',
        points: [
          GpsPoint(
            latitude: 13.0827,
            longitude: 80.2707,
            altitude: 10.5,
            speed: 3.2,
            accuracy: 4.0,
            timestamp: DateTime.parse('2026-10-21T06:01:00Z'),
          ),
        ],
      );
      expect(telemetryRes.savedPoints, 1);
      expect(
          capturedHeaders['/api/v1/runs/4b68e9d3/telemetry']?['Authorization'],
          'Bearer $testToken');

      // Live HUD
      final liveStats = await service.getLiveRunStats('4b68e9d3');
      expect(liveStats.distanceKm, 3.42);
      expect(liveStats.durationFormatted, '20:40');

      // Polyline Path
      final runPath = await service.getRunPath('4b68e9d3');
      expect(runPath.totalPoints, 85);
      expect(runPath.path.first.latitude, 13.0827);

      // Pause run with Bearer Auth
      final pauseRes = await service.pauseRun('4b68e9d3');
      expect(pauseRes.status, 'paused');
      expect(capturedHeaders['/api/v1/runs/4b68e9d3/pause']?['Authorization'],
          'Bearer $testToken');

      // Resume run with Bearer Auth
      final resumeRes = await service.resumeRun('4b68e9d3');
      expect(resumeRes.status, 'in_progress');
      expect(capturedHeaders['/api/v1/runs/4b68e9d3/resume']?['Authorization'],
          'Bearer $testToken');

      // Finish run with Bearer Auth
      final finishRes = await service.finishRun(
        '4b68e9d3',
        const FinishRunRequest(steps: 4520, calories: 280, elevationGainM: 8.5),
      );
      expect(finishRes.canClaimTerritory, true);
      expect(finishRes.paceFormatted, "6'02\"");
      expect(capturedHeaders['/api/v1/runs/4b68e9d3/finish']?['Authorization'],
          'Bearer $testToken');

      // Summary
      final summaryRes = await service.getRunSummary('4b68e9d3');
      expect(summaryRes.calories, 280);
    });

    // 5. Turf Conquest & Territories
    test(
        '5. Claim territory and challenge territory with Bearer Auth and details',
        () async {
      final tokenStore = InMemoryTokenStore(testToken);
      ApiConfig.setTokenStore(tokenStore);
      final capturedHeaders = <String, Map<String, String>>{};

      final mockClient = MockClient((request) async {
        capturedHeaders[request.url.path] = request.headers;

        if (request.url.path == '/api/v1/territories/claim-from-run') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'message': 'Territory claimed successfully',
              'territory_id': 3,
              'territory_name': 'Marina Beach (North)',
              'area_km2': 2.14,
              'perimeter_km': 3.82,
              'owner_username': 'runner1',
              'owner_avatar': 'https://example.com/avatar.jpg',
              'polygon_wkt': 'POLYGON ((...))',
              'badge_earned': 'Marina Beach (North) Conqueror',
              'share_text':
                  'I just claimed Marina Beach (North) (2.14 km²) on BASER! Can you conquer my turf? #RunToClaim'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/territories/1') {
          return http.Response(
            jsonEncode({
              'id': 1,
              'name': 'Marina Beach (North)',
              'area_km2': 2.4,
              'perimeter_km': 4.2,
              'claimed_on': 'Oct 15, 2026',
              'owner_id': '1',
              'owner_username': 'adventurer99',
              'owner_avatar': 'https://example.com/avatar.jpg',
              'owner_color': '#00E5FF',
              'total_runs': 3,
              'total_km': 52.0,
              'days_active': 6,
              'polygon_wkt': 'POLYGON ((...))',
              'is_owner': false
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/territories/1/challenge') {
          return http.Response(
            jsonEncode({
              'challenge_id': 'chal_98a72b1c',
              'territory_id': 1,
              'territory_name': 'Marina Beach (North)',
              'current_owner': 'adventurer99',
              'challenger_id': '2',
              'status': 'challenge_active',
              'instructions':
                  'Run around Marina Beach (North) and complete the loop to steal this territory from @adventurer99!'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final client = ApiClient(httpClient: mockClient, tokenStore: tokenStore);
      final service = TerritoriesService(client: client);

      // Claim from run
      final claimRes =
          await service.claimTerritoryFromRun(const ClaimFromRunRequest(
        activityId: '4b68e9d3',
        territoryName: 'Marina Beach (North)',
      ));
      expect(claimRes.territoryId, 3);
      expect(
          capturedHeaders['/api/v1/territories/claim-from-run']
              ?['Authorization'],
          'Bearer $testToken');

      // Territory detail
      final detail = await service.getTerritoryDetails(1, currentUserId: '2');
      expect(detail.name, 'Marina Beach (North)');
      expect(detail.isOwner, false);

      // Challenge owner
      final chalRes = await service.challengeTerritory(1);
      expect(chalRes.challengeId, 'chal_98a72b1c');
      expect(
          capturedHeaders['/api/v1/territories/1/challenge']?['Authorization'],
          'Bearer $testToken');
    });

    // 6. Clubs & Leaderboard
    test('6. List clubs, leaderboard, and join club with Bearer Auth',
        () async {
      final tokenStore = InMemoryTokenStore(testToken);
      ApiConfig.setTokenStore(tokenStore);
      final capturedHeaders = <String, Map<String, String>>{};

      final mockClient = MockClient((request) async {
        capturedHeaders[request.url.path] = request.headers;

        if (request.url.path == '/api/v1/clubs') {
          return http.Response(
            jsonEncode({
              'total': 1,
              'clubs': [
                {
                  'id': 1,
                  'name': 'Chennai Runners',
                  'description':
                      'A community of runners exploring and claiming Chennai.',
                  'avatar_url': 'https://example.com/club.jpg',
                  'color': '#E91E63',
                  'member_count': 245,
                  'territory_count': 12,
                  'total_km': 1420.5,
                  'is_joined': true
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/clubs/1/leaderboard') {
          return http.Response(
            jsonEncode({
              'club_id': 1,
              'club_name': 'Chennai Runners',
              'total_members': 245,
              'total_territories': 12,
              'leaderboard': [
                {
                  'rank': 1,
                  'user_id': '2',
                  'username': 'runvicky',
                  'avatar_url': 'https://example.com/vicky.jpg',
                  'territories': 8,
                  'total_km': 120.4,
                  'is_current_user': false
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/api/v1/clubs/1/join') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'message': 'Successfully joined Chennai Runners!'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final client = ApiClient(httpClient: mockClient, tokenStore: tokenStore);
      final service = ClubsService(client: client);

      // List clubs
      final clubList = await service.listClubs(userId: '1');
      expect(clubList.clubs.first.name, 'Chennai Runners');

      // Leaderboard
      final lb = await service.getClubLeaderboard(1, currentUserId: '1');
      expect(lb.leaderboard.first.username, 'runvicky');

      // Join club with Bearer Auth
      final joinRes = await service.joinClub(1);
      expect(joinRes.status, 'success');
      expect(capturedHeaders['/api/v1/clubs/1/join']?['Authorization'],
          'Bearer $testToken');
    });

    // 7. Profile, History & Badges
    test(
        '7. Profile GET /users/me, PUT /users/identity, GET /users/{id}/runs, and achievements',
        () async {
      final tokenStore = InMemoryTokenStore(testToken);
      ApiConfig.setTokenStore(tokenStore);
      final capturedHeaders = <String, Map<String, String>>{};

      final mockClient = MockClient((request) async {
        capturedHeaders[request.url.path] = request.headers;

        if (request.url.path == '/users/me') {
          return http.Response(
            jsonEncode({
              'id': 1,
              'username': 'runner1',
              'email': 'runner1@example.com',
              'first_name': 'Arun',
              'avatar_url': 'https://example.com/avatar.jpg',
              'city': 'Chennai, India',
              'territory_color': '#00E5FF',
              'total_territories': 3,
              'total_km': 42.5,
              'total_runs': 8,
              'club_id': 1,
              'club_name': 'Chennai Runners'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/users/identity') {
          return http.Response(
            jsonEncode({
              'user_id': '1',
              'username': 'arun_runner',
              'territory_color': '#00E5FF',
              'avatar_url': 'https://example.com/new_avatar.jpg',
              'message': 'Identity updated successfully'
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/users/1/runs') {
          return http.Response(
            jsonEncode({
              'user_id': '1',
              'total_runs': 1,
              'runs': [
                {
                  'id': 10,
                  'activity_id': '4b68e9d3-6311-4f18-bb5e-a61250cf16e8',
                  'title': 'Marina Beach Morning Loop',
                  'date': '2026-10-21T06:00:00Z',
                  'distance_km': 3.42,
                  'duration': '20:40',
                  'pace': "6'02\"",
                  'calories': 280,
                  'status': 'completed'
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else if (request.url.path == '/users/1/achievements') {
          return http.Response(
            jsonEncode({
              'user_id': '1',
              'total_badges': 3,
              'achievements': [
                {
                  'id': 1,
                  'title': 'First Territory',
                  'description': 'Claimed your very first base at Marina Beach',
                  'badge_icon': 'crown',
                  'unlocked_at': '2026-10-21 06:25:00'
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final client = ApiClient(httpClient: mockClient, tokenStore: tokenStore);
      final service = UsersService(client: client);

      // GET /users/me
      final me = await service.getCurrentUserProfile();
      expect(me.username, 'runner1');
      expect(me.totalTerritories, 3);
      expect(
          capturedHeaders['/users/me']?['Authorization'], 'Bearer $testToken');

      // PUT /users/identity
      final updated = await service.updateIdentity(const UpdateIdentityRequest(
        username: 'arun_runner',
        territoryColor: '#00E5FF',
        avatarUrl: 'https://example.com/new_avatar.jpg',
      ));
      expect(updated.username, 'arun_runner');
      expect(capturedHeaders['/users/identity']?['Authorization'],
          'Bearer $testToken');

      // GET /users/1/runs
      final runs = await service.getUserRuns('1');
      expect(runs.runs.first.title, 'Marina Beach Morning Loop');
      expect(capturedHeaders['/users/1/runs']?['Authorization'],
          'Bearer $testToken');

      // GET /users/1/achievements
      final ach = await service.getUserAchievements('1');
      expect(ach.achievements.first.title, 'First Territory');
    });
  });
}
