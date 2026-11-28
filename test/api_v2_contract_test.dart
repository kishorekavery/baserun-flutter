import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/base_item.dart';
import 'package:run_to_claim/data/models/club_leaderboard_member.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/models/gps_point.dart';
import 'package:run_to_claim/data/models/run_summary_response.dart';
import 'package:run_to_claim/data/models/territory_claimed_response.dart';
import 'package:run_to_claim/data/services/app_info_service.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/clubs_service.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/runs_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/data/services/territories_service.dart';
import 'package:run_to_claim/data/services/users_service.dart';
import 'package:run_to_claim/features/clubs/clubs_screen.dart';
import 'package:run_to_claim/features/home/home_map_screen.dart';
import 'package:run_to_claim/features/home/main_shell_screen.dart';
import 'package:run_to_claim/features/profile/edit_profile_screen.dart';
import 'package:run_to_claim/features/profile/profile_screen.dart';
import 'package:run_to_claim/features/run/run_launcher.dart';
import 'package:run_to_claim/features/run/run_models.dart';
import 'package:run_to_claim/features/run/run_summary_screen.dart';
import 'package:run_to_claim/features/run/run_tracker.dart';
import 'package:run_to_claim/features/territory/territory_claimed_screen.dart';
import 'package:run_to_claim/features/territory/territory_details_screen.dart';
import 'package:run_to_claim/features/welcome/welcome_screen.dart';

import 'helpers/fake_backend.dart';

/// Payload shapes from the updated api.md (v2 backend).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeBackend backend;
  late FakeGeolocatorPlatform geo;
  late DeviceLocationService location;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    backend = FakeBackend();
    ApiConfig.setTokenStore(InMemoryTokenStore('test_token'));
    SessionService.instance
      ..configure(
        auth: AuthService(client: backend.apiClient()),
        users: UsersService(client: backend.apiClient()),
      )
      ..setUser(FullUserProfileResponse.fromJson(FakeBackend.profile));
    geo = FakeGeolocatorPlatform();
    location = DeviceLocationService(platform: geo);
    await location.resetLocationEnabled();
  });

  Widget app(Widget home, {Route<dynamic>? Function(RouteSettings)? routes}) =>
      MaterialApp(
        home: home,
        onGenerateRoute: (settings) =>
            routes?.call(settings) ??
            MaterialPageRoute(
              settings: settings,
              builder: (_) => Scaffold(body: Text('route:${settings.name}')),
            ),
      );

  const v2Detail = {
    'id': 42,
    'name': 'Marina Circuit Alpha',
    'status': 'active',
    'area_km2': 0.4215,
    'perimeter_km': 3.42,
    'claimed_on': 'Oct 18, 2026',
    'held_since': '2026-10-18T10:00:00Z',
    'owner_id': '2',
    'owner_username': 'runvicky',
    'owner_avatar': '',
    'owner_color': '#E91E63',
    'club_name': 'Marina Striders',
    'record_pace': "5'45\"",
    'record_pace_seconds': 345,
    'defense_level': 3,
    'times_defended': 4,
    'times_challenged': 2,
    'total_runs': 5,
    'total_km': 17.1,
    'days_active': 6,
    'polygon_wkt': FakeBackend.marinaWkt,
    'is_owner': false,
    'is_user_territory': false,
    'can_challenge': true,
  };

  group('models parse v2 and legacy keys', () {
    test('leaderboard prefers runner_name / territories_held', () {
      final m = ClubLeaderboardMember.fromJson(const {
        'rank': 1,
        'user_id': '14',
        'runner_name': 'chennairunner',
        'runner_avatar': 'https://x/a.png',
        'territories_held': 4,
        'total_km': 42.8,
        'avg_pace': "5'12\"",
      });
      expect(m.username, 'chennairunner');
      expect(m.territories, 4);
      expect(m.avatarUrl, 'https://x/a.png');
      expect(m.avgPace, "5'12\"");
    });

    test('run summary reads v2 fields with safe defaults for v1', () {
      final v2 = RunSummaryResponse.fromJson(const {
        'activity_id': 'a',
        'status': 'completed',
        'distance_km': 3.42,
        'duration_seconds': 1335,
        'total_steps': 4210,
        'is_loop_closed': true,
        'can_claim_territory': true,
        'is_claimed': false,
        'suggested_area_km2': 0.4215,
        'badges_earned': ['First Steps'],
      });
      expect(v2.steps, 4210);
      expect(v2.isLoopClosed, isTrue);
      expect(v2.badgesEarned, ['First Steps']);
      final v1 = RunSummaryResponse.fromJson(const {'activity_id': 'a'});
      expect(v1.isLoopClosed, isNull);
      expect(v1.badgesEarned, isEmpty);
    });

    test('bases prefer area_km2 / perimeter_km over legacy m² / m', () {
      final v2 = BaseItem.fromJson(const {
        'id': 1,
        'area': 421500.0,
        'perimeter': 3420.0,
        'area_km2': 0.4215,
        'perimeter_km': 3.42,
        'owner_color': '#00E5FF',
      });
      expect(v2.areaKm2, 0.4215);
      expect(v2.color, '#00E5FF');
      final v1 = BaseItem.fromJson(
          const {'id': 1, 'area': 2400000.0, 'perimeter': 4200.0});
      expect(v1.areaKm2, 2.4);
      expect(v1.perimeterKm, 4.2);
    });

    test('profile stats are parsed', () {
      final p = FullUserProfileResponse.fromJson({
        ...FakeBackend.profile,
        'bio': 'Hi',
        'stats': {'avg_pace': "5'42\"", 'bases_claimed': 14, 'bases_held': 4},
      });
      expect(p.stats?.avgPace, "5'42\"");
      expect(p.stats?.basesClaimed, 14);
      expect(p.bio, 'Hi');
    });
  });

  group('auth levels', () {
    test('optional auth attaches the token but never ends the session',
        () async {
      String? sentAuth;
      var expired = 0;
      ApiClient.onUnauthorized = () => expired++;
      addTearDown(() => ApiClient.onUnauthorized = null);
      final client = ApiClient(
        httpClient: MockClient((r) async {
          sentAuth = r.headers['Authorization'];
          return http.Response('{"detail":"revoked"}', 401);
        }),
        tokenStore: InMemoryTokenStore('tok'),
        baseUrl: 'https://api.test',
      );
      await expectLater(
        TerritoriesService(client: client).getHomeMap(lat: 1, lng: 2),
        throwsA(isA<ApiException>()),
      );
      expect(sentAuth, 'Bearer tok');
      expect(expired, 0);
    });

    test('optional auth works anonymously', () async {
      String? sentAuth = 'unset';
      final client = ApiClient(
        httpClient: MockClient((r) async {
          sentAuth = r.headers['Authorization'];
          return http.Response('{"total":0,"clubs":[]}', 200);
        }),
        tokenStore: InMemoryTokenStore(),
        baseUrl: 'https://api.test',
      );
      await ClubsService(client: client).listClubs();
      expect(sentAuth, isNull);
    });
  });

  group('run tracking', () {
    GpsPoint fix(double lat, double lng, int s) => GpsPoint(
          latitude: lat,
          longitude: lng,
          timestamp: DateTime.utc(2026, 10, 24, 6).add(Duration(seconds: s)),
          accuracy: 5,
        );

    test(
        'telemetry sends steps/active_seconds and adopts the server loop verdict',
        () async {
      backend.on(
          'POST /api/v1/runs/act_test_1/telemetry',
          (_) => FakeBackend.json({
                'status': 'success',
                'message': 'telemetry recorded',
                'saved_points': 2,
                'total_received': 2,
                'is_loop_closed': true,
              }));
      final t = RunTracker(
          activityId: 'act_test_1',
          runs: RunsService(client: backend.apiClient()));
      addTearDown(t.dispose);
      t.addFix(fix(13.0827, 80.2820, 0));
      t.addFix(fix(13.0836, 80.2820, 30));
      t.tick();
      await t.flushTelemetry(force: true);

      final body =
          backend.lastBody('POST', '/api/v1/runs/act_test_1/telemetry');
      expect(body['active_seconds'], 1);
      expect(body['steps'], isA<int>());
      expect(t.isLoopClosed, isTrue);
    });

    test('409 run already completed drops the buffer instead of retrying',
        () async {
      backend.on(
          'POST /api/v1/runs/act_test_1/telemetry',
          (_) => FakeBackend.json(
              {'detail': 'Run is already completed', 'code': 'CONFLICT'}, 409));
      final t = RunTracker(
          activityId: 'act_test_1',
          runs: RunsService(client: backend.apiClient()));
      addTearDown(t.dispose);
      t.addFix(fix(13.0827, 80.2820, 0));
      await t.flushTelemetry(force: true);
      expect(t.pendingTelemetry, 0);
    });

    test('loop rule matches the server: >= 300 m and within 50 m', () {
      expect(RunTracker.minLoopKm, 0.3);
      expect(RunTracker.closeLoopM, 50);
    });

    test('offline activity ids use the backend format', () {
      expect(RunLauncher.newOfflineActivityId(),
          matches(RegExp(r'^act_[0-9a-f]{24}$')));
    });
  });

  group('screens', () {
    testWidgets('offline start still opens the run with a client id',
        (tester) async {
      geo.permissionStatus = LocationPermission.whileInUse;
      geo.currentPosition = fakePosition(13.0827, 80.2707);
      backend.on('POST /api/v1/runs/start',
          (_) => throw http.ClientException('offline'));
      RunStartArgs? opened;
      await tester.pumpWidget(app(
        MainShellScreen(
            locationService: location,
            runsService: RunsService(client: backend.apiClient())),
        routes: (s) => s.name == '/run-in-progress'
            ? MaterialPageRoute(builder: (_) {
                opened = s.arguments as RunStartArgs;
                return const Scaffold(body: Text('run screen'));
              })
            : null,
      ));
      await tester.pump();
      await tester.tap(find.byKey(const Key('bottom_nav_run_btn')));
      await tester.pumpAndSettle();

      expect(opened?.activityId, startsWith('act_'));
      expect(find.text('run screen'), findsOneWidget);
    });

    testWidgets('home map asks for the visible viewport', (tester) async {
      geo.permissionStatus = LocationPermission.whileInUse;
      geo.currentPosition = fakePosition(13.0827, 80.2707);
      await tester.pumpWidget(app(HomeMapScreen(
        territoriesService: TerritoriesService(client: backend.apiClient()),
        locationService: location,
        onStartRun: (_) {},
      )));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final q = backend
          .requestsTo('GET', '/api/v1/map/home')
          .last
          .url
          .queryParameters;
      expect(q.keys, containsAll(['min_lat', 'min_lng', 'max_lat', 'max_lng']));
      expect(double.parse(q['min_lat']!), lessThan(13.0827));
      expect(double.parse(q['max_lat']!), greaterThan(13.0827));
      expect(
          backend
              .requestsTo('GET', '/api/v1/map/home')
              .last
              .headers['Authorization'],
          'Bearer test_token');
    });

    testWidgets(
        'rival territory: battle stats and Challenge Base starts a targeted run',
        (tester) async {
      geo.permissionStatus = LocationPermission.whileInUse;
      geo.currentPosition = fakePosition(13.0827, 80.2707);
      backend
        ..on('GET /api/v1/territories/42', (_) => FakeBackend.json(v2Detail))
        ..on(
            'POST /api/v1/territories/42/challenge',
            (_) => FakeBackend.json({
                  'challenge_id': 'chal_1',
                  'territory_id': 42,
                  'territory_name': 'Marina Circuit Alpha',
                  'current_owner': 'runvicky',
                  'challenger_id': '14',
                  'status': 'challenge_active',
                  'target_pace': "5'45\"",
                  'target_distance_km': 3.42,
                  'instructions': 'Run it faster than 5\'45" /km!',
                }));
      RunStartArgs? opened;
      await tester.pumpWidget(app(
        TerritoryDetailsScreen(
          territoryId: 42,
          territoriesService: TerritoriesService(client: backend.apiClient()),
          runLauncher: RunLauncher(
              runs: RunsService(client: backend.apiClient()),
              location: location),
        ),
        routes: (s) => s.name == '/run-in-progress'
            ? MaterialPageRoute(builder: (_) {
                opened = s.arguments as RunStartArgs;
                return const Scaffold(body: Text('run screen'));
              })
            : null,
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('territory_battle_stats')), findsOneWidget);
      expect(find.text("5'45\""), findsOneWidget);
      expect(find.text('4/2'), findsOneWidget);
      final btn = find.byKey(const Key('challenge_button'));
      await tester.scrollUntilVisible(btn, 200,
          scrollable: find.byType(Scrollable).first);
      await tester
          .tap(find.descendant(of: btn, matching: find.byType(ElevatedButton)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('start_challenge_run')));
      await tester.pumpAndSettle();

      final start = backend.lastBody('POST', '/api/v1/runs/start');
      expect(start['target_territory_id'], 42);
      expect(start.containsKey('route_mode'), isFalse);
      expect(opened?.targetPace, "5'45\"");
      expect(opened?.routePoints, hasLength(5));
    });

    testWidgets(
        'own territory offers Fortify Base; can_challenge false hides Challenge',
        (tester) async {
      backend.on(
          'GET /api/v1/territories/42',
          (_) => FakeBackend.json(
              {...v2Detail, 'is_owner': true, 'can_challenge': false}));
      await tester.pumpWidget(app(TerritoryDetailsScreen(
        territoryId: 42,
        territoriesService: TerritoriesService(client: backend.apiClient()),
      )));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
          find.byKey(const Key('fortify_button')), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Fortify Base'), findsOneWidget);
      expect(find.byKey(const Key('challenge_button')), findsNothing);
    });

    for (final (status, title) in [
      ('success', 'Territory Claimed!'),
      ('fortified', 'Base Fortified!'),
      ('takeover', 'Hostile Takeover!'),
      ('challenge_failed', 'Challenge Failed'),
    ]) {
      testWidgets('claim outcome "$status" shows "$title"', (tester) async {
        final claimed = TerritoryClaimedResponse.fromJson({
          'status': status,
          'message': '',
          'territory_id': 42,
          'territory_name': 'Marina Circuit Alpha',
          'area_km2': 0.42,
          'perimeter_km': 3.42,
          'owner_username': 'chennairunner',
          'owner_avatar': '',
          'polygon_wkt': FakeBackend.marinaWkt,
          'defense_level': 3,
          'badges_earned': ['Hostile Takeover'],
          'share_text': '',
        });
        await tester.pumpWidget(
            app(TerritoryClaimedScreen(result: ClaimResult(claimed: claimed))));
        await tester.pump();
        expect(find.text(title), findsOneWidget);
        expect(find.text('Defense level 3'),
            status == 'challenge_failed' ? findsNothing : findsOneWidget);
      });
    }

    testWidgets(
        'server says loop open: no claim, history message, badges shown',
        (tester) async {
      final run = CompletedRun(
        summary: RunSummaryResponse.fromJson(const {
          'activity_id': 'act_test_1',
          'title': 'Morning run',
          'distance_km': 1.2,
          'is_loop_closed': false,
          'can_claim_territory': false,
          'badges_earned': ['First Steps'],
        }),
        points: [
          GpsPoint(
              latitude: 13.08, longitude: 80.28, timestamp: DateTime(2026)),
          GpsPoint(
              latitude: 13.09, longitude: 80.28, timestamp: DateTime(2026)),
          GpsPoint(
              latitude: 13.09, longitude: 80.29, timestamp: DateTime(2026)),
        ],
        isClosedLoop: true, // local guess is overruled by the server
        localDistanceKm: 1.2,
        activeSeconds: 400,
      );
      await tester.pumpWidget(app(RunSummaryScreen(run: run)));
      await tester.pump();
      expect(find.text('LOOP NOT CLOSED'), findsOneWidget);
      expect(find.textContaining('Activity saved to your run history'),
          findsOneWidget);
      expect(find.text('New badge: First Steps'), findsOneWidget);
      expect(find.text('Claim This Base'), findsNothing);
    });

    testWidgets('profile shows bio, stats, and paginated run history',
        (tester) async {
      SessionService.instance.setUser(null);
      backend
        ..on(
            'GET /users/me',
            (_) => FakeBackend.json({
                  ...FakeBackend.profile,
                  'bio': 'Conquering Marina Beach.',
                  'favorite_base': 'Marina Circuit Alpha',
                  'stats': {
                    'total_runs': 28,
                    'total_km': 128.4,
                    'total_duration_hours': 14.3,
                    'bases_claimed': 14,
                    'bases_held': 4,
                    'avg_pace': "5'42\"",
                  },
                }))
        ..on('GET /users/14/runs', (r) {
          final offset = int.parse(r.url.queryParameters['offset'] ?? '0');
          final n = offset == 0 ? 20 : 5;
          return FakeBackend.json({
            'user_id': '14',
            'total_runs': 25,
            'runs': [
              for (var i = 0; i < n; i++)
                {
                  'id': offset + i,
                  'activity_id': 'a${offset + i}',
                  'title': 'Run ${offset + i}',
                  'date': '2026-10-24T01:35:10Z',
                  'distance_km': 3.4,
                  'duration': '22:15',
                  'pace': "6'30\"",
                  'calories': 300,
                  'status': 'completed',
                  'is_claimed': i == 0,
                  'badge': i == 0 ? 'Claimed Base' : 'Open Run',
                },
            ],
          });
        });
      await tester.pumpWidget(app(ProfileScreen(
          usersService: UsersService(client: backend.apiClient()))));
      await tester.pumpAndSettle();

      expect(find.text('Conquering Marina Beach.'), findsOneWidget);
      expect(find.byKey(const Key('profile_stats')), findsOneWidget);
      expect(find.text("5'42\""), findsOneWidget);

      await tester.ensureVisible(find.text('My Runs'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My Runs'));
      await tester.pumpAndSettle();
      expect(find.text('Claimed Base'), findsOneWidget);
      expect(find.textContaining('Oct 24, 2026'), findsWidgets);
      final more = find.text('Load more');
      await tester.dragUntilVisible(
          more, find.byType(ListView).last, const Offset(0, -300));
      await tester.ensureVisible(more);
      await tester.pumpAndSettle();
      await tester.tap(more);
      await tester.pumpAndSettle();
      final calls = backend.requestsTo('GET', '/users/14/runs');
      expect(calls.map((r) => r.url.queryParameters['offset']), ['0', '20']);
      expect(find.text('Load more'), findsNothing);
    });

    testWidgets('leaving a club calls /leave', (tester) async {
      backend.on(
          'POST /api/v1/clubs/1/leave',
          (_) => FakeBackend.json({
                'status': 'success',
                'message': 'You left the club',
                'club_id': null,
                'territories_transferred': 2,
              }));
      await tester.pumpWidget(app(ClubsScreen(
          clubsService: ClubsService(client: backend.apiClient()))));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('leave_club_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave').last);
      await tester.pumpAndSettle();
      expect(backend.requestsTo('POST', '/api/v1/clubs/1/leave'), hasLength(1));
    });

    testWidgets(
        'premium swatches are locked; edit profile sends changed fields only',
        (tester) async {
      backend.on(
          'GET /api/v1/app/color-palette',
          (_) => FakeBackend.json({
                'colors': [
                  {
                    'name': 'Electric Cyan',
                    'hex': '#00E5FF',
                    'is_premium': false
                  },
                  {'name': 'Blaze Gold', 'hex': '#FFD700', 'is_premium': true},
                ],
              }));
      await tester.pumpWidget(app(EditProfileScreen(
        authService: AuthService(client: backend.apiClient()),
      )));
      await tester.pumpAndSettle();

      final gold = find.byTooltip('Blaze Gold — premium');
      await tester.ensureVisible(gold);
      await tester.tap(gold);
      await tester.pump();
      await tester.enterText(
          find.byKey(const Key('bio_field')), 'Coastal runner');
      await tester.pump();
      await tester.tap(find.byKey(const Key('save_profile')));
      await tester.pumpAndSettle();

      // The locked color wasn't selected, so only the bio is sent.
      expect(backend.lastBody('PUT', '/users/identity'),
          {'bio': 'Coastal runner'});
    });

    testWidgets('outdated builds are asked to update', (tester) async {
      ApiConfig.setTokenStore(InMemoryTokenStore());
      backend.on(
          'GET /api/v1/app/config',
          (_) => FakeBackend.json({
                'app_name': 'BASER',
                'current_season': 'Season 2: Coastline',
                'active_season': 'Season 1',
                'min_version': '2.0.0',
                'maintenance_mode': false,
              }));
      await tester.pumpWidget(app(WelcomeScreen(
        appInfoService: AppInfoService(client: backend.apiClient()),
        appVersion: '1.9.9',
      )));
      await tester.pumpAndSettle();
      expect(find.textContaining('Update required'), findsOneWidget);
      expect(find.text('SEASON 2: COASTLINE'), findsOneWidget);
      expect(find.text('Get Started'), findsNothing);
    });

    test('version comparison is numeric', () {
      expect(WelcomeScreen.compareVersions('1.10.0', '1.9.2'), 1);
      expect(WelcomeScreen.compareVersions('1.0.0', '1.0.0+5'), 0);
      expect(WelcomeScreen.compareVersions('0.9', '1.0.0'), -1);
    });
  });

  test('fake backend helper encodes JSON', () {
    expect(jsonDecode(FakeBackend.json({'a': 1}).body), {'a': 1});
  });
}
