import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/api/api_config.dart';

typedef FakeHandler = FutureOr<http.Response> Function(http.Request request);

/// In-memory stand-in for the BaseRun backend. Fixtures mirror responses
/// captured from the deployed API so tests exercise real payload shapes.
class FakeBackend {
  FakeBackend({Map<String, FakeHandler>? overrides}) {
    _handlers.addAll(defaultHandlers());
    if (overrides != null) _handlers.addAll(overrides);
  }

  final Map<String, FakeHandler> _handlers = {};
  final List<http.Request> requests = [];

  /// Registers or replaces a handler keyed by `METHOD /path`.
  void on(String key, FakeHandler handler) => _handlers[key] = handler;

  late final MockClient client = MockClient((request) async {
    requests.add(request);
    final key = '${request.method} ${request.url.path}';
    final handler = _handlers[key];
    if (handler == null) return json({'detail': 'Not Found'}, 404);
    return handler(request);
  });

  ApiClient apiClient({String? token = 'test_token'}) => ApiClient(
        httpClient: client,
        tokenStore: InMemoryTokenStore(token),
      );

  List<http.Request> requestsTo(String method, String path) =>
      requests.where((r) => r.method == method && r.url.path == path).toList();

  Map<String, dynamic> lastBody(String method, String path) =>
      jsonDecode(requestsTo(method, path).last.body) as Map<String, dynamic>;

  static http.Response json(Object body, [int status = 200]) => http.Response(
        jsonEncode(body),
        status,
        headers: {'content-type': 'application/json'},
      );

  static const profile = {
    'id': 14,
    'username': 'chennairunner',
    'email': 'runner@example.com',
    'first_name': 'Vikram',
    'last_name': 'R',
    'avatar_url': '',
    'city': 'Chennai, India',
    'territory_color': '#00E5FF',
    'total_territories': 2,
    'total_km': 42.8,
    'total_runs': 12,
    'club_id': 1,
    'club_name': 'Chennai Runners',
    'bio':
        'Conquering Marina Beach one mile at a time, before the sun gets too hot.',
    'favorite_base': 'Marina Beach (North)',
    'stats': {
      'total_runs': 12,
      'total_km': 42.8,
      'total_duration_hours': 4.6,
      'bases_claimed': 3,
      'bases_held': 2,
      'avg_pace': "5'42\"",
    },
  };

  static const marinaWkt =
      'POLYGON((80.2707 13.0827, 80.2707 13.0937, 80.2817 13.0937, 80.2817 13.0827, 80.2707 13.0827))';
  static const annaNagarWkt =
      'POLYGON((80.2100 13.0850, 80.2100 13.0950, 80.2200 13.0950, 80.2200 13.0850, 80.2100 13.0850))';

  static Map<String, FakeHandler> defaultHandlers() => {
        'GET /api/v1/app/config': (_) => json({
              'app_name': 'Run to Claim',
              'tagline': 'YOUR RUN. YOUR TERRITORY. A BIGGER WORLD.',
              'version': '1.0.0',
              'active_season': 'Season 1: Coastal Turf Wars',
              'welcome_quote': 'Run. Explore. Claim. Belong.',
            }),
        'GET /api/v1/app/color-palette': (_) => json({
              'colors': [
                {'name': 'Neon Cyan', 'hex': '#00E5FF'},
                {'name': 'Electric Magenta', 'hex': '#E91E63'},
              ],
            }),
        'GET /auth/check-username': (r) => json({
              'username': r.url.queryParameters['username'],
              'available': true,
              'message': 'Username is available',
            }),
        'GET /users/me': (_) => json(profile),
        'PUT /users/identity': (_) => json({
              'user_id': '14',
              'username': 'chennairunner',
              'territory_color': '#00E5FF',
              'avatar_url': '',
              'message': 'Identity updated successfully',
            }),
        'GET /users/14/achievements': (_) => json({
              'user_id': '14',
              'total_badges': 1,
              'achievements': [
                {
                  'id': 1,
                  'title': 'First Territory',
                  'description': 'Claimed your very first base',
                  'badge_icon': 'crown',
                  'unlocked_at': '2026-10-23 18:34:12',
                },
              ],
            }),
        'GET /api/v1/map/home': (_) => json({
              'active_runners_nearby': 4,
              'user_territories_count': 1,
              'club_territories_count': 1,
              'unclaimed_territories_count': 0,
              'territories': [
                {
                  'id': 1,
                  'name': 'Marina Beach (North)',
                  'owner_id': '14',
                  'owner_username': 'chennairunner',
                  'owner_color': '#00E5FF',
                  'club_name': 'Chennai Runners',
                  'club_color': '#E91E63',
                  'area_km2': 2.4,
                  'polygon_wkt': marinaWkt,
                  'is_user_territory': true,
                  'is_club_territory': false,
                },
                {
                  'id': 2,
                  'name': 'Anna Nagar Central',
                  'owner_id': '2',
                  'owner_username': 'runvicky',
                  'owner_color': '#E91E63',
                  'club_name': 'Chennai Runners',
                  'club_color': '#E91E63',
                  'area_km2': 3.1,
                  'polygon_wkt': annaNagarWkt,
                  'is_user_territory': false,
                  'is_club_territory': true,
                },
              ],
            }),
        'GET /api/v1/territories/nearby': (_) => json({
              'latitude': 13.0827,
              'longitude': 80.2707,
              'radius_km': 5.0,
              'total_nearby': 2,
              'territories': [],
            }),
        'GET /api/v1/territories/2': (_) => json({
              'id': 2,
              'name': 'Anna Nagar Central',
              'area_km2': 3.1,
              'perimeter_km': 4.8,
              'claimed_on': 'Oct 23, 2026',
              'owner_id': '2',
              'owner_username': 'runvicky',
              'owner_avatar': '',
              'owner_color': '#E91E63',
              'total_runs': 3,
              'total_km': 52.0,
              'days_active': 1,
              'polygon_wkt': annaNagarWkt,
              'is_owner': false,
              'club_name': 'Chennai Runners',
              'record_pace': "5'45\"",
              'defense_level': 3,
              'times_defended': 4,
              'times_challenged': 2,
              'can_challenge': true,
            }),
        'POST /api/v1/territories/2/challenge': (_) => json({
              'challenge_id': 'chal_1',
              'territory_id': 2,
              'territory_name': 'Anna Nagar Central',
              'current_owner': 'runvicky',
              'challenger_id': '14',
              'status': 'pending',
              'instructions':
                  'Run a loop around Anna Nagar Central to steal it!',
            }),
        'POST /api/v1/runs/start': (r) {
          final body = jsonDecode(r.body) as Map<String, dynamic>;
          return json({
            'activity_id': 'act_test_1',
            'user_id': '14',
            'title': body['title'] ?? 'City Run',
            'status': 'in_progress',
            'start_time': '2026-10-23T06:30:00Z',
            'message': 'Run session started successfully',
          });
        },
        'POST /api/v1/runs/act_test_1/telemetry': (r) {
          final body = jsonDecode(r.body) as Map<String, dynamic>;
          final n = (body['points'] as List).length;
          return json({
            'status': 'success',
            'message': 'telemetry recorded',
            'saved_points': n,
            'total_received': n,
          });
        },
        'POST /api/v1/runs/act_test_1/pause': (_) => json({
              'activity_id': 'act_test_1',
              'status': 'paused',
              'message': 'Run paused',
            }),
        'POST /api/v1/runs/act_test_1/resume': (_) => json({
              'activity_id': 'act_test_1',
              'status': 'in_progress',
              'message': 'Run resumed',
            }),
        'POST /api/v1/runs/act_test_1/finish': (r) {
          final body = jsonDecode(r.body) as Map<String, dynamic>;
          return json({
            'activity_id': 'act_test_1',
            'user_id': '14',
            'title': 'Base Circuit',
            'status': 'completed',
            'date_formatted': 'Oct 23, 2026 - 06:45 AM',
            'distance_km': body['distance_km'] ?? 0.0,
            'duration_formatted': '22:15',
            'pace_formatted': "6'30\"",
            'steps': body['steps'] ?? 0,
            'calories': body['calories'] ?? 0,
            'avg_speed_kmh': 9.2,
            'elevation_gain_m': 12.0,
            'can_claim_territory': true,
          });
        },
        'POST /api/v1/territories/claim-from-run': (r) {
          final body = jsonDecode(r.body) as Map<String, dynamic>;
          return json({
            'status': 'success',
            'message': 'Territory claimed successfully!',
            'territory_id': 4,
            'territory_name': body['territory_name'],
            'area_km2': body['area_km2'] ?? 0.0,
            'perimeter_km': body['perimeter_km'] ?? 0.0,
            'owner_username': 'chennairunner',
            'owner_avatar': '',
            'polygon_wkt': marinaWkt,
            'badge_earned': 'Conqueror',
            'share_text': 'I just claimed it!',
          });
        },
        'GET /api/v1/clubs': (_) => json({
              'total': 2,
              'clubs': [
                {
                  'id': 1,
                  'name': 'Chennai Runners',
                  'description': 'A community of runners exploring Chennai.',
                  'avatar_url': '',
                  'color': '#E91E63',
                  'member_count': 245,
                  'territory_count': 12,
                  'total_km': 1420.5,
                  'is_joined': true,
                },
                {
                  'id': 3,
                  'name': 'Marina Striders',
                  'description': 'Coastal runners.',
                  'avatar_url': '',
                  'color': '#2196F3',
                  'member_count': 180,
                  'territory_count': 8,
                  'total_km': 1150.2,
                  'is_joined': false,
                },
              ],
            }),
        'POST /api/v1/clubs/3/join': (_) => json({
              'status': 'success',
              'message': 'Successfully joined Marina Striders!',
              'club_id': 3,
            }),
        'GET /api/v1/clubs/1/leaderboard': (_) => json({
              'club_id': 1,
              'club_name': 'Chennai Runners',
              'total_members': 2,
              'total_territories': 2,
              'leaderboard': [
                {
                  'rank': 1,
                  'user_id': '2',
                  'username': 'runvicky',
                  'avatar_url': '',
                  'territories': 9,
                  'total_km': 120.4,
                  'is_current_user': false,
                },
                {
                  'rank': 2,
                  'user_id': '14',
                  'username': 'chennairunner',
                  'avatar_url': '',
                  'territories': 2,
                  'total_km': 42.8,
                  'is_current_user': true,
                },
              ],
            }),
      };
}

Position fakePosition(
  double lat,
  double lng, {
  DateTime? at,
  double accuracy = 5,
  double altitude = 10,
  double heading = 0,
  double speed = 3,
}) =>
    Position(
      latitude: lat,
      longitude: lng,
      timestamp: at ?? DateTime.now(),
      accuracy: accuracy,
      altitude: altitude,
      altitudeAccuracy: 1,
      heading: heading,
      headingAccuracy: 1,
      speed: speed,
      speedAccuracy: 0.2,
    );

/// Scriptable geolocator for permission and position tests.
class FakeGeolocatorPlatform extends GeolocatorPlatform {
  bool serviceEnabled = true;
  LocationPermission permissionStatus = LocationPermission.denied;
  Position? currentPosition;
  bool appSettingsOpened = false;
  bool locationSettingsOpened = false;
  Future<LocationPermission> Function()? onRequestPermission;
  final StreamController<Position> positions = StreamController.broadcast();

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permissionStatus;

  @override
  Future<LocationPermission> requestPermission() async {
    if (onRequestPermission != null) return onRequestPermission!();
    return permissionStatus;
  }

  @override
  Future<Position> getCurrentPosition(
      {LocationSettings? locationSettings}) async {
    return currentPosition ?? fakePosition(13.0827, 80.2707);
  }

  @override
  Future<Position?> getLastKnownPosition(
      {bool forceLocationManager = false}) async {
    return currentPosition;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsOpened = true;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsOpened = true;
    return true;
  }

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) =>
      positions.stream;
}
