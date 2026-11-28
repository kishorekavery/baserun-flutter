import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/models/gps_point.dart';
import 'package:run_to_claim/data/models/run_summary_response.dart';
import 'package:run_to_claim/data/models/territory_claimed_response.dart';
import 'package:run_to_claim/data/services/app_info_service.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/clubs_service.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/pedometer_service.dart';
import 'package:run_to_claim/data/services/route_proximity_service.dart';
import 'package:run_to_claim/data/services/runs_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/data/services/territories_service.dart';
import 'package:run_to_claim/data/services/users_service.dart';
import 'package:run_to_claim/features/auth/auth_screen.dart';
import 'package:run_to_claim/features/auth/profile_setup_screen.dart';
import 'package:run_to_claim/features/clubs/clubs_screen.dart';
import 'package:run_to_claim/features/home/home_map_screen.dart';
import 'package:run_to_claim/features/home/main_shell_screen.dart';
import 'package:run_to_claim/features/location/location_permission_screen.dart';
import 'package:run_to_claim/features/profile/edit_profile_screen.dart';
import 'package:run_to_claim/features/profile/profile_screen.dart';
import 'package:run_to_claim/features/run/run_in_progress_screen.dart';
import 'package:run_to_claim/features/run/run_models.dart';
import 'package:run_to_claim/features/run/run_summary_screen.dart';
import 'package:run_to_claim/features/territory/territory_claimed_screen.dart';
import 'package:run_to_claim/features/territory/territory_details_screen.dart';
import 'package:run_to_claim/features/welcome/welcome_screen.dart';

import 'helpers/fake_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeBackend backend;
  late FakeGeolocatorPlatform geo;
  late DeviceLocationService location;

  final profile = FullUserProfileResponse.fromJson(FakeBackend.profile);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    backend = FakeBackend();
    ApiConfig.setTokenStore(InMemoryTokenStore('test_token'));
    SessionService.instance
      ..configure(
        auth: AuthService(client: backend.apiClient()),
        users: UsersService(client: backend.apiClient()),
      )
      ..setUser(profile);
    geo = FakeGeolocatorPlatform();
    location = DeviceLocationService(platform: geo);
    await location.resetLocationEnabled();
    RouteProximityService().reset();
  });

  Widget app(Widget home, {Route<dynamic>? Function(RouteSettings)? routes}) {
    return MaterialApp(
      home: home,
      onGenerateRoute: (settings) {
        final custom = routes?.call(settings);
        if (custom != null) return custom;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => Scaffold(body: Text('route:${settings.name}')),
        );
      },
    );
  }

  group('Welcome', () {
    testWidgets(
        'shows branding from /app/config and Get Started when signed out',
        (tester) async {
      ApiConfig.setTokenStore(InMemoryTokenStore());
      SessionService.instance.setUser(null);
      await tester.pumpWidget(app(
        WelcomeScreen(
          appInfoService: AppInfoService(client: backend.apiClient()),
          appVersion: '1.0.0',
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Get Started'), findsOneWidget);
      expect(find.text('SEASON 1: COASTAL TURF WARS'), findsOneWidget);
    });

    testWidgets('signed-in runner skips onboarding', (tester) async {
      geo.permissionStatus = LocationPermission.whileInUse;
      await tester.pumpWidget(app(
        WelcomeScreen(
          appInfoService: AppInfoService(client: backend.apiClient()),
          appVersion: '1.0.0',
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('route:/home'), findsOneWidget);
      expect(backend.requestsTo('GET', '/users/me'), isNotEmpty);
    });

    testWidgets('maintenance mode blocks entry', (tester) async {
      ApiConfig.setTokenStore(InMemoryTokenStore());
      backend.on(
          'GET /api/v1/app/config',
          (_) => FakeBackend.json(
              {'app_name': 'BASER', 'maintenance_mode': true}));
      await tester.pumpWidget(app(
        WelcomeScreen(
          appInfoService: AppInfoService(client: backend.apiClient()),
          appVersion: '1.0.0',
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.textContaining('down for maintenance'), findsOneWidget);
      expect(find.text('Get Started'), findsNothing);
    });

    testWidgets('maintenance mode also holds back signed-in runners',
        (tester) async {
      geo.permissionStatus = LocationPermission.whileInUse;
      backend.on(
          'GET /api/v1/app/config',
          (_) => FakeBackend.json(
              {'app_name': 'BASER', 'maintenance_mode': true}));
      await tester.pumpWidget(app(
        WelcomeScreen(
          appInfoService: AppInfoService(client: backend.apiClient()),
          appVersion: '1.0.0',
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('route:/home'), findsNothing);
      expect(find.textContaining('down for maintenance'), findsOneWidget);
    });
  });

  group('Auth', () {
    testWidgets('login screen has no demo credentials or fake SSO buttons',
        (tester) async {
      await tester.pumpWidget(app(AuthScreen(
        mode: AuthMode.login,
        authService: AuthService(client: backend.apiClient()),
      )));
      await tester.pump();

      expect(find.text('Ready to move?'), findsOneWidget);
      expect(find.text('Continue with Google'), findsNothing);
      final fields =
          tester.widgetList<TextFormField>(find.byType(TextFormField));
      for (final f in fields) {
        expect(f.controller!.text, isEmpty);
      }
    });

    testWidgets('successful login loads profile and routes onward',
        (tester) async {
      backend.on(
          'POST /api/v1/bases/login',
          (_) => FakeBackend.json({
                'access_token': 'jwt_abc',
                'token_type': 'bearer',
                'message': 'Login successful',
                'expires_in': 86400,
              }));
      SessionService.instance.setUser(null);

      await tester.pumpWidget(app(AuthScreen(
        mode: AuthMode.login,
        authService: AuthService(client: backend.apiClient()),
      )));
      await tester.enterText(find.byType(TextFormField).at(0), 'chennairunner');
      await tester.enterText(
          find.byType(TextFormField).at(1), 'SecurePassword123!');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
      await tester.pumpAndSettle();

      expect(backend.lastBody('POST', '/api/v1/bases/login'), {
        'username': 'chennairunner',
        'password': 'SecurePassword123!',
      });
      expect(await ApiConfig.getToken(), 'jwt_abc');
      expect(SessionService.instance.userId, '14');
      expect(find.text('route:/location-permission'), findsOneWidget);
    });

    testWidgets('wrong password shows a friendly error', (tester) async {
      backend.on('POST /api/v1/bases/login',
          (_) => FakeBackend.json({'detail': 'Invalid credentials'}, 401));

      await tester.pumpWidget(app(AuthScreen(
        mode: AuthMode.login,
        authService: AuthService(client: backend.apiClient()),
      )));
      await tester.enterText(find.byType(TextFormField).at(0), 'chennairunner');
      await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
      await tester.pumpAndSettle();

      expect(
          find.text('Incorrect username/email or password.'), findsOneWidget);
    });

    testWidgets('login retries a capitalised identifier in lowercase',
        (tester) async {
      // Mirrors the backend: exact, case-sensitive username match.
      backend.on('POST /api/v1/bases/login', (r) {
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        return body['username'] == 'chennairunner'
            ? FakeBackend.json({
                'access_token': 'jwt_abc',
                'message': 'login successful',
                'expires_in': 86400,
              })
            : FakeBackend.json({'detail': 'user not found'}, 404);
      });
      SessionService.instance.setUser(null);

      await tester.pumpWidget(app(AuthScreen(
        mode: AuthMode.login,
        authService: AuthService(client: backend.apiClient()),
      )));
      await tester.enterText(
          find.byType(TextFormField).at(0), 'ChennaiRunner ');
      await tester.enterText(
          find.byType(TextFormField).at(1), 'SecurePassword123!');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
      await tester.pumpAndSettle();

      final sent = backend
          .requestsTo('POST', '/api/v1/bases/login')
          .map((r) => (jsonDecode(r.body) as Map)['username'])
          .toList();
      expect(sent, ['ChennaiRunner', 'chennairunner']);
      expect(find.text('route:/location-permission'), findsOneWidget);
    });

    testWidgets('unknown account gets a clear message', (tester) async {
      backend.on('POST /api/v1/bases/login',
          (_) => FakeBackend.json({'detail': 'user not found'}, 404));
      await tester.pumpWidget(app(AuthScreen(
        mode: AuthMode.login,
        authService: AuthService(client: backend.apiClient()),
      )));
      await tester.enterText(find.byType(TextFormField).at(0), 'nobody');
      await tester.enterText(find.byType(TextFormField).at(1), 'whatever1');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
      await tester.pumpAndSettle();

      expect(find.text('No account found with that username or email.'),
          findsOneWidget);
      // Already lowercase, so no pointless retry.
      expect(backend.requestsTo('POST', '/api/v1/bases/login'), hasLength(1));
    });

    testWidgets('register keeps username and email lowercase and unmangled',
        (tester) async {
      backend.on(
          'POST /api/v1/bases/register',
          (_) => FakeBackend.json({
                'message': 'user created',
                'access_token': 'jwt_new',
                'user_id': '14',
              }));
      await tester.pumpWidget(app(AuthScreen(
        mode: AuthMode.register,
        authService: AuthService(client: backend.apiClient()),
      )));
      final fields = find.byType(TextFormField);
      final username = tester.widget<TextField>(
          find.descendant(of: fields.at(0), matching: find.byType(TextField)));
      expect(username.autocorrect, isFalse);
      expect(username.enableSuggestions, isFalse);

      await tester.enterText(fields.at(0), 'Speedy_Alex');
      await tester.enterText(fields.at(2), 'Alex@Example.com');
      await tester.enterText(fields.at(3), 'Password1');
      await tester.enterText(fields.at(4), 'Password1');
      await tester.pump(const Duration(milliseconds: 400));
      final submit = find.widgetWithText(ElevatedButton, 'Create account');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      final body = backend.lastBody('POST', '/api/v1/bases/register');
      expect(body['username'], 'speedy_alex');
      expect(body['email'], 'alex@example.com');
      expect(find.text('route:/profile-setup'), findsOneWidget);
    });

    testWidgets('register shows FastAPI validation errors readably',
        (tester) async {
      backend.on(
          'POST /api/v1/bases/register',
          (_) => FakeBackend.json({
                'detail': [
                  {
                    'type': 'value_error',
                    'loc': ['body', 'email'],
                    'msg':
                        'value is not a valid email address: An email address must have an @-sign.',
                  },
                ],
              }, 422));

      await tester.pumpWidget(app(AuthScreen(
        mode: AuthMode.register,
        authService: AuthService(client: backend.apiClient()),
      )));
      await tester.enterText(find.byType(TextFormField).at(0), 'new_runner');
      await tester.enterText(find.byType(TextFormField).at(2), 'a@b.co');
      await tester.enterText(find.byType(TextFormField).at(3), 'Password1');
      await tester.enterText(find.byType(TextFormField).at(4), 'Password1');
      await tester.pump(const Duration(milliseconds: 400));
      final submit = find.widgetWithText(ElevatedButton, 'Create account');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Email: Value is not a valid email address'),
          findsOneWidget);
    });
  });

  group('Location permission', () {
    testWidgets('renders checklist and real nearby count after permission',
        (tester) async {
      geo.permissionStatus = LocationPermission.denied;
      geo.onRequestPermission = () async => LocationPermission.whileInUse;

      await tester.pumpWidget(app(LocationPermissionScreen(
        locationService: location,
        territoriesService: TerritoriesService(client: backend.apiClient()),
      )));
      await tester.pumpAndSettle();

      expect(find.text('Track your runs with GPS'), findsOneWidget);
      expect(find.text('Show territories near you'), findsOneWidget);

      final enable = find.widgetWithText(ElevatedButton, 'Enable Location');
      await tester.ensureVisible(enable);
      await tester.tap(enable);
      await tester.pumpAndSettle();

      expect(
          backend.requestsTo('GET', '/api/v1/territories/nearby'), isNotEmpty);
      expect(find.text('route:/home'), findsOneWidget);
    });
  });

  group('Home map', () {
    testWidgets('loads /map/home for the signed-in user and offers Start Run',
        (tester) async {
      geo.permissionStatus = LocationPermission.whileInUse;
      geo.currentPosition = fakePosition(13.0827, 80.2707);
      IdentifiedRoute? started;
      var tapped = false;

      await tester.pumpWidget(app(HomeMapScreen(
        territoriesService: TerritoriesService(client: backend.apiClient()),
        locationService: location,
        onStartRun: (r) {
          tapped = true;
          started = r;
        },
      )));
      await tester.pumpAndSettle();

      final req = backend.requestsTo('GET', '/api/v1/map/home').last;
      expect(req.url.queryParameters['user_id'], '14');
      expect(req.url.queryParameters['lat'], '13.0827');
      expect(find.text('Ready to Run?'), findsOneWidget);
      expect(find.textContaining('Nearest territory'), findsOneWidget);

      await tester.tap(find.byKey(const Key('home_start_run_button')));
      expect(tapped, isTrue);
      expect(started?.territoryId, 1);
    });

    testWidgets('shows a retry banner when the map fails to load',
        (tester) async {
      backend.on('GET /api/v1/map/home',
          (_) => FakeBackend.json({'detail': 'boom'}, 500));
      await tester.pumpWidget(app(HomeMapScreen(
        territoriesService: TerritoriesService(client: backend.apiClient()),
        locationService: location,
      )));
      await tester.pumpAndSettle();

      expect(find.textContaining('Something went wrong on our side'),
          findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('Shell', () {
    testWidgets('bottom nav has Home, Clubs and Profile', (tester) async {
      await tester.pumpWidget(app(MainShellScreen(locationService: location)));
      await tester.pump();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Clubs'), findsWidgets);
      expect(find.text('Explore'), findsNothing);
      expect(find.byKey(const Key('bottom_nav_run_btn')), findsOneWidget);
    });

    testWidgets(
        'Run button starts exactly one backend run and opens the run screen',
        (tester) async {
      geo.permissionStatus = LocationPermission.whileInUse;
      geo.currentPosition = fakePosition(13.0827, 80.2707);
      RunStartArgs? opened;

      await tester.pumpWidget(app(
        MainShellScreen(
          locationService: location,
          runsService: RunsService(client: backend.apiClient()),
        ),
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

      expect(backend.requestsTo('POST', '/api/v1/runs/start'), hasLength(1));
      final startBody = backend.lastBody('POST', '/api/v1/runs/start');
      // Identity comes from the token; the spec's start fields are sent.
      expect(startBody.containsKey('user_id'), isFalse);
      expect(startBody['route_mode'], 'free_run');
      expect(startBody['start_latitude'], 13.0827);
      expect(startBody['device_info'], isNotEmpty);
      expect(opened?.activityId, 'act_test_1');
      expect(opened?.startLocation, const LatLng(13.0827, 80.2707));
      expect(find.text('run screen'), findsOneWidget);
    });

    testWidgets('Run button explains when location is denied', (tester) async {
      geo.permissionStatus = LocationPermission.deniedForever;
      await tester.pumpWidget(app(MainShellScreen(
        locationService: location,
        runsService: RunsService(client: backend.apiClient()),
      )));
      await tester.pump();
      await tester.tap(find.byKey(const Key('bottom_nav_run_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Location needed'), findsOneWidget);
      expect(backend.requestsTo('POST', '/api/v1/runs/start'), isEmpty);
    });
  });

  group('Run flow', () {
    Future<void> feed(
        WidgetTester tester, List<List<double>> pts, DateTime t0) async {
      for (var i = 0; i < pts.length; i++) {
        geo.positions.add(fakePosition(
          pts[i][0],
          pts[i][1],
          at: t0.add(Duration(seconds: 30 * i)),
        ));
        // Fixes hop through two broadcast streams before reaching the HUD.
        await tester.pump();
        await tester.pump();
      }
    }

    testWidgets('HUD starts at zero with no simulated movement',
        (tester) async {
      await tester.pumpWidget(app(RunInProgressScreen(
        args: const RunStartArgs(activityId: 'act_test_1', title: 'Base Run'),
        runsService: RunsService(client: backend.apiClient()),
        locationService: location,
        pedometerService: PedometerService(rawStepStream: const Stream.empty()),
      )));
      await tester.pump(const Duration(seconds: 5));

      expect(find.text('Running'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);
      expect(find.textContaining('0.00', findRichText: true), findsWidgets);
      expect(find.textContaining('00:05', findRichText: true), findsOneWidget);
      expect(find.text('Waiting for GPS…'), findsOneWidget);
    });

    testWidgets(
        'closing a GPS loop, finishing and claiming hits the real endpoints',
        (tester) async {
      const start = LatLng(13.0827, 80.2820);
      await tester.pumpWidget(app(
        RunInProgressScreen(
          args: const RunStartArgs(
            activityId: 'act_test_1',
            title: 'Neighborhood Circuit',
            startLocation: start,
          ),
          runsService: RunsService(client: backend.apiClient()),
          locationService: location,
          pedometerService:
              PedometerService(rawStepStream: const Stream.empty()),
        ),
        routes: (s) => switch (s.name) {
          '/run-summary' => MaterialPageRoute(
              settings: s,
              builder: (_) => RunSummaryScreen(
                run: s.arguments as CompletedRun,
                territoriesService:
                    TerritoriesService(client: backend.apiClient()),
              ),
            ),
          '/territory-claimed' => MaterialPageRoute(
              settings: s,
              builder: (_) =>
                  TerritoryClaimedScreen(result: s.arguments as ClaimResult),
            ),
          _ => null,
        },
      ));
      await tester.pump();

      await feed(
          tester,
          [
            [13.0827, 80.2820],
            [13.0836, 80.2820],
            [13.0845, 80.2820],
            [13.0845, 80.2829],
            [13.0836, 80.2829],
            [13.0827, 80.2829],
            [13.08272, 80.28202],
          ],
          DateTime.now());

      expect(find.text('Base Circuit Closed!'), findsOneWidget);
      expect(find.text('CLAIM'), findsOneWidget);

      await tester.tap(find.byKey(const Key('run_pause_button')));
      await tester.pumpAndSettle();
      expect(backend.requestsTo('POST', '/api/v1/runs/act_test_1/pause'),
          hasLength(1));

      await tester.tap(find.byKey(const Key('run_finish_button')));
      await tester.pumpAndSettle();

      final finish = backend.lastBody('POST', '/api/v1/runs/act_test_1/finish');
      expect((finish['points'] as List).length, 7);
      expect(finish['distance_km'], closeTo(0.59, 0.03));
      expect(backend.requestsTo('POST', '/api/v1/runs/act_test_1/telemetry'),
          isNotEmpty);

      expect(find.text('BASE TERRITORY FORMED'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Marina South Base');
      final claim = find.byKey(const Key('claim_territory_button'));
      await tester.ensureVisible(claim);
      await tester.tap(claim);
      await tester.pumpAndSettle();

      final claimBody =
          backend.lastBody('POST', '/api/v1/territories/claim-from-run');
      expect(claimBody['activity_id'], 'act_test_1');
      expect(claimBody['territory_name'], 'Marina South Base');
      expect((claimBody['area_km2'] as num) > 0, isTrue);
      expect((claimBody['points'] as List).length, 7);
      expect(find.text('Territory Claimed!'), findsOneWidget);
      expect(find.text('Badge earned: Conqueror'), findsOneWidget);
    });

    testWidgets('lock overlay blocks controls until long-press',
        (tester) async {
      await tester.pumpWidget(app(RunInProgressScreen(
        args: const RunStartArgs(activityId: 'act_test_1', title: 'Base Run'),
        runsService: RunsService(client: backend.apiClient()),
        locationService: location,
        pedometerService: PedometerService(rawStepStream: const Stream.empty()),
      )));
      await tester.pump();

      await tester.tap(find.byKey(const Key('run_lock_button')));
      await tester.pump();
      expect(find.byKey(const Key('run_unlock_overlay')), findsOneWidget);

      await tester.tap(find.byKey(const Key('run_unlock_overlay')));
      await tester.pump();
      expect(find.text('Pause'), findsOneWidget);
      expect(
          backend.requestsTo('POST', '/api/v1/runs/act_test_1/pause'), isEmpty);

      await tester.longPress(find.byKey(const Key('run_unlock_overlay')));
      await tester.pump();
      expect(find.byKey(const Key('run_unlock_overlay')), findsNothing);
    });

    testWidgets('a finish failure keeps the runner on the run screen',
        (tester) async {
      backend.on('POST /api/v1/runs/act_test_1/finish',
          (_) => FakeBackend.json({'detail': 'db down'}, 503));
      await tester.pumpWidget(app(RunInProgressScreen(
        args: const RunStartArgs(activityId: 'act_test_1', title: 'Base Run'),
        runsService: RunsService(client: backend.apiClient()),
        locationService: location,
        pedometerService: PedometerService(rawStepStream: const Stream.empty()),
      )));
      await tester.pump();
      await tester.tap(find.byKey(const Key('run_pause_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('run_finish_button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Couldn\'t save your run'), findsOneWidget);
      expect(find.text('Paused'), findsOneWidget);
    });

    testWidgets('finish that timed out server-side recovers via /summary',
        (tester) async {
      backend.on('POST /api/v1/runs/act_test_1/finish',
          (_) => FakeBackend.json({'detail': 'gateway timeout'}, 504));
      backend.on(
          'GET /api/v1/runs/act_test_1/summary',
          (_) => FakeBackend.json({
                'activity_id': 'act_test_1',
                'title': 'Base Run',
                'status': 'completed',
                'distance_km': 0.0,
                'can_claim_territory': false,
              }));
      await tester.pumpWidget(app(
        RunInProgressScreen(
          args: const RunStartArgs(activityId: 'act_test_1', title: 'Base Run'),
          runsService: RunsService(client: backend.apiClient()),
          locationService: location,
          pedometerService:
              PedometerService(rawStepStream: const Stream.empty()),
        ),
        routes: (s) => s.name == '/run-summary'
            ? MaterialPageRoute(builder: (_) => const Text('summary shown'))
            : null,
      ));
      await tester.pump();
      await tester.tap(find.byKey(const Key('run_pause_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('run_finish_button')));
      await tester.pumpAndSettle();

      expect(find.text('summary shown'), findsOneWidget);
    });

    testWidgets('an expired token mid-run does not tear down the run screen',
        (tester) async {
      await tester.pumpWidget(app(RunInProgressScreen(
        args: const RunStartArgs(activityId: 'act_test_1', title: 'Base Run'),
        runsService: RunsService(client: backend.apiClient()),
        locationService: location,
        pedometerService: PedometerService(rawStepStream: const Stream.empty()),
      )));
      await tester.pump();
      expect(SessionService.instance.shouldRedirectOnExpiry, isFalse);

      await tester.pumpWidget(const SizedBox());
      expect(SessionService.instance.shouldRedirectOnExpiry, isTrue);
    });

    testWidgets('open loop summary does not offer a claim', (tester) async {
      final run = CompletedRun(
        summary: RunSummaryResponse.fromJson(const {
          'activity_id': 'act_test_1',
          'title': 'Out and back',
          'distance_km': 1.2,
          'can_claim_territory': true,
        }),
        points: [
          GpsPoint(
              latitude: 13.08, longitude: 80.28, timestamp: DateTime(2026)),
          GpsPoint(
              latitude: 13.09, longitude: 80.28, timestamp: DateTime(2026)),
        ],
        isClosedLoop: false,
        localDistanceKm: 1.2,
        activeSeconds: 400,
      );
      await tester.pumpWidget(app(RunSummaryScreen(run: run)));
      await tester.pump();

      expect(find.text('LOOP NOT CLOSED'), findsOneWidget);
      expect(find.text('Submit for Territory Claim'), findsNothing);
      expect(find.text('Back to Map'), findsOneWidget);
    });
  });

  group('Territory', () {
    testWidgets('details load from the API and challenge shows instructions',
        (tester) async {
      await tester.pumpWidget(app(TerritoryDetailsScreen(
        territoryId: 2,
        territoriesService: TerritoriesService(client: backend.apiClient()),
      )));
      await tester.pumpAndSettle();

      final req = backend.requestsTo('GET', '/api/v1/territories/2').last;
      expect(req.url.queryParameters['current_user_id'], '14');
      expect(find.text('RIVAL ZONE'), findsOneWidget);
      expect(find.text('@runvicky'), findsOneWidget);

      final challenge = find.byKey(const Key('challenge_button'));
      await tester.scrollUntilVisible(challenge, 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(challenge);
      await tester.pumpAndSettle();

      // No body needed: the challenger is identified by the token.
      expect(
          backend.lastBody('POST', '/api/v1/territories/2/challenge'), isEmpty);
      expect(find.text('Run a loop around Anna Nagar Central to steal it!'),
          findsOneWidget);
    });

    testWidgets('missing territory shows a not-found message', (tester) async {
      await tester.pumpWidget(app(TerritoryDetailsScreen(
        territoryId: 999,
        territoriesService: TerritoriesService(client: backend.apiClient()),
      )));
      await tester.pumpAndSettle();

      expect(find.text('This territory no longer exists.'), findsOneWidget);
    });

    testWidgets('claimed screen renders server result', (tester) async {
      final claimed = TerritoryClaimedResponse.fromJson(jsonDecode(jsonEncode({
        'status': 'success',
        'message': 'Territory claimed successfully!',
        'territory_id': 4,
        'territory_name': 'Marina South Base',
        'area_km2': 0.45,
        'perimeter_km': 3.42,
        'owner_username': 'chennairunner',
        'owner_avatar': '',
        'polygon_wkt': FakeBackend.marinaWkt,
        'share_text': 'I just claimed it!',
      })) as Map<String, dynamic>);
      await tester.pumpWidget(app(TerritoryClaimedScreen(
        result: ClaimResult(claimed: claimed),
      )));
      await tester.pump();

      expect(find.text('Territory Claimed!'), findsOneWidget);
      expect(find.text('Marina South Base'), findsOneWidget);
      expect(find.text('View Territory'), findsOneWidget);
    });
  });

  group('Profile & clubs', () {
    testWidgets('profile shows real stats and achievements', (tester) async {
      await tester.pumpWidget(app(ProfileScreen(
        usersService: UsersService(client: backend.apiClient()),
      )));
      await tester.pumpAndSettle();

      expect(find.text('@chennairunner'), findsOneWidget);
      expect(find.text('Vikram R'), findsOneWidget);
      expect(find.text('42.8'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('1 badge unlocked'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('1 badge unlocked'), findsOneWidget);
      expect(find.text('Statistics'), findsNothing);
    });

    testWidgets('profile shows an error instead of a fake runner',
        (tester) async {
      SessionService.instance.setUser(null);
      backend.on(
          'GET /users/me', (_) => FakeBackend.json({'detail': 'x'}, 500));
      await tester.pumpWidget(app(ProfileScreen(
        usersService: UsersService(client: backend.apiClient()),
      )));
      await tester.pumpAndSettle();

      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('adventurer99'), findsNothing);
    });

    testWidgets('clubs list, join and leaderboard use the API', (tester) async {
      await tester.pumpWidget(app(ClubsScreen(
        clubsService: ClubsService(client: backend.apiClient()),
      )));
      await tester.pumpAndSettle();

      expect(find.text('MY CLUB'), findsOneWidget);
      expect(find.text('Marina Striders'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Join'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Join').last);
      await tester.pumpAndSettle();
      final join = backend.requestsTo('POST', '/api/v1/clubs/3/join').single;
      expect(join.url.queryParameters['user_id'], '14');

      await tester
          .tap(find.widgetWithText(OutlinedButton, 'Leaderboard').first);
      await tester.pumpAndSettle();
      expect(find.text('chennairunner (you)'), findsOneWidget);
    });
  });

  group('Small phone layout (360x640, 130% text)', () {
    Future<void> onSmallPhone(WidgetTester tester, Widget screen) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3.0;
      // Large system font, a common accessibility setting.
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(app(screen));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // Any RenderFlex overflow surfaces as a test exception.
      expect(tester.takeException(), isNull);
    }

    final completed = CompletedRun(
      summary: RunSummaryResponse.fromJson(const {
        'activity_id': 'act_test_1',
        'title': 'A very long run title that keeps going on and on',
        'date_formatted': 'Oct 23, 2026 - 06:45 AM',
        'distance_km': 12.345,
        'duration_formatted': '1:02:15',
        'pace_formatted': "5'02\"",
        'steps': 15234,
        'calories': 812,
        'avg_speed_kmh': 11.9,
        'elevation_gain_m': 120.0,
        'can_claim_territory': true,
        'polygon_wkt': FakeBackend.marinaWkt,
      }),
      points: [
        GpsPoint(
            latitude: 13.0827, longitude: 80.2707, timestamp: DateTime(2026)),
        GpsPoint(
            latitude: 13.0937, longitude: 80.2707, timestamp: DateTime(2026)),
        GpsPoint(
            latitude: 13.0937, longitude: 80.2817, timestamp: DateTime(2026)),
      ],
      isClosedLoop: true,
      localDistanceKm: 12.3,
      activeSeconds: 3735,
    );

    testWidgets(
        'login',
        (t) => onSmallPhone(
            t,
            AuthScreen(
              mode: AuthMode.login,
              authService: AuthService(client: backend.apiClient()),
            )));
    testWidgets(
        'register',
        (t) => onSmallPhone(
            t,
            AuthScreen(
              mode: AuthMode.register,
              authService: AuthService(client: backend.apiClient()),
            )));
    testWidgets(
        'identity',
        (t) => onSmallPhone(
            t,
            ProfileSetupScreen(
              authService: AuthService(client: backend.apiClient()),
            )));
    testWidgets(
        'edit profile',
        (t) => onSmallPhone(
            t,
            EditProfileScreen(
              authService: AuthService(client: backend.apiClient()),
            )));
    testWidgets(
        'location',
        (t) => onSmallPhone(
            t,
            LocationPermissionScreen(
              locationService: location,
              territoriesService:
                  TerritoriesService(client: backend.apiClient()),
            )));
    testWidgets(
        'home',
        (t) => onSmallPhone(
            t,
            HomeMapScreen(
              territoriesService:
                  TerritoriesService(client: backend.apiClient()),
              locationService: location,
              onStartRun: (_) {},
            )));
    testWidgets(
        'run in progress',
        (t) => onSmallPhone(
            t,
            RunInProgressScreen(
              args: const RunStartArgs(
                activityId: 'act_test_1',
                title: 'A very long route name around the whole lake loop',
              ),
              runsService: RunsService(client: backend.apiClient()),
              locationService: location,
              pedometerService:
                  PedometerService(rawStepStream: const Stream.empty()),
            )));
    testWidgets('run summary',
        (t) => onSmallPhone(t, RunSummaryScreen(run: completed)));
    testWidgets(
        'territory details',
        (t) => onSmallPhone(
            t,
            TerritoryDetailsScreen(
              territoryId: 2,
              territoriesService:
                  TerritoriesService(client: backend.apiClient()),
            )));
    testWidgets(
        'profile',
        (t) => onSmallPhone(
            t,
            ProfileScreen(
              usersService: UsersService(client: backend.apiClient()),
            )));
    testWidgets(
        'clubs',
        (t) => onSmallPhone(
            t,
            ClubsScreen(
              clubsService: ClubsService(client: backend.apiClient()),
            )));
  });
}
