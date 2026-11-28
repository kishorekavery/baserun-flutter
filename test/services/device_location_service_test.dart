import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/territories_service.dart';
import 'package:run_to_claim/features/auth/profile_setup_screen.dart';
import 'package:run_to_claim/features/home/home_map_screen.dart';
import 'package:run_to_claim/features/location/location_permission_screen.dart';

import '../helpers/fake_backend.dart' show FakeBackend;

class FakeGeolocatorPlatform extends GeolocatorPlatform {
  bool serviceEnabled = true;
  LocationPermission permissionStatus = LocationPermission.denied;
  Position? currentPosition;
  bool appSettingsOpened = false;
  bool locationSettingsOpened = false;
  Future<LocationPermission> Function()? onRequestPermission;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permissionStatus;

  @override
  Future<LocationPermission> requestPermission() async {
    if (onRequestPermission != null) {
      return onRequestPermission!();
    }
    return permissionStatus;
  }

  @override
  Future<Position> getCurrentPosition(
      {LocationSettings? locationSettings}) async {
    return currentPosition ??
        Position(
          longitude: 80.2707,
          latitude: 13.0827,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 10.0,
          altitudeAccuracy: 1.0,
          heading: 0.0,
          headingAccuracy: 1.0,
          speed: 0.0,
          speedAccuracy: 0.0,
        );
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
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    return Stream.value(
      currentPosition ??
          Position(
            longitude: 80.2707,
            latitude: 13.0827,
            timestamp: DateTime.now(),
            accuracy: 5.0,
            altitude: 10.0,
            altitudeAccuracy: 1.0,
            heading: 0.0,
            headingAccuracy: 1.0,
            speed: 0.0,
            speedAccuracy: 0.0,
          ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FlutterSecureStorage.setMockInitialValues({});

  group('DeviceLocationService Tests', () {
    late FakeGeolocatorPlatform fakePlatform;
    late DeviceLocationService locationService;

    setUp(() async {
      fakePlatform = FakeGeolocatorPlatform();
      locationService = DeviceLocationService(platform: fakePlatform);
      await locationService.resetLocationEnabled();
    });

    test('isLocationServiceEnabled reports correctly', () async {
      fakePlatform.serviceEnabled = true;
      expect(await locationService.isLocationServiceEnabled(), true);

      fakePlatform.serviceEnabled = false;
      expect(await locationService.isLocationServiceEnabled(), false);
    });

    test(
        'requestLocationAccessAndGetCurrentPosition succeeds when granted and marks enabled',
        () async {
      fakePlatform.serviceEnabled = true;
      fakePlatform.permissionStatus = LocationPermission.denied;
      fakePlatform.onRequestPermission = () async {
        fakePlatform.permissionStatus = LocationPermission.whileInUse;
        return LocationPermission.whileInUse;
      };
      fakePlatform.currentPosition = Position(
        latitude: 12.9716,
        longitude: 77.5946,
        timestamp: DateTime.now(),
        accuracy: 3.0,
        altitude: 920.0,
        altitudeAccuracy: 1.0,
        heading: 90.0,
        headingAccuracy: 1.0,
        speed: 2.5,
        speedAccuracy: 0.5,
      );

      final result =
          await locationService.requestLocationAccessAndGetCurrentPosition();

      expect(result.granted, true);
      expect(result.serviceEnabled, true);
      expect(result.position, isNotNull);
      expect(result.position!.latitude, 12.9716);
      expect(result.position!.longitude, 77.5946);
      expect(locationService.currentPosition?.latitude, 12.9716);

      // Verify that location is now marked as enabled once
      expect(await locationService.hasLocationBeenEnabled(), true);
    });

    test('requestLocationAccess returns error when location services disabled',
        () async {
      fakePlatform.serviceEnabled = false;

      final result =
          await locationService.requestLocationAccessAndGetCurrentPosition();

      expect(result.granted, false);
      expect(result.serviceEnabled, false);
      expect(result.errorMessage, contains('Location services are disabled'));
    });

    test('requestLocationAccess returns error when permission denied forever',
        () async {
      fakePlatform.serviceEnabled = true;
      fakePlatform.permissionStatus = LocationPermission.deniedForever;

      final result =
          await locationService.requestLocationAccessAndGetCurrentPosition();

      expect(result.granted, false);
      expect(result.permission, LocationPermission.deniedForever);
      expect(result.errorMessage, contains('permanently denied'));
    });

    test('requestLocationAccess returns error when permission denied',
        () async {
      fakePlatform.serviceEnabled = true;
      fakePlatform.permissionStatus = LocationPermission.denied;

      final result =
          await locationService.requestLocationAccessAndGetCurrentPosition();

      expect(result.granted, false);
      expect(result.permission, LocationPermission.denied);
      expect(result.errorMessage, contains('denied'));
    });

    test('openAppSettings and openLocationSettings invoke platform methods',
        () async {
      await locationService.openAppSettings();
      expect(fakePlatform.appSettingsOpened, true);

      await locationService.openLocationSettings();
      expect(fakePlatform.locationSettingsOpened, true);
    });

    test(
        'markLocationEnabled and hasLocationBeenEnabled remember enabled status',
        () async {
      expect(await locationService.hasLocationBeenEnabled(), false);

      await locationService.markLocationEnabled();
      expect(await locationService.hasLocationBeenEnabled(), true);

      await locationService.resetLocationEnabled();
      expect(await locationService.hasLocationBeenEnabled(), false);
    });
  });

  group('Location Permission Bypass Once Enabled Tests', () {
    late FakeGeolocatorPlatform fakePlatform;
    late DeviceLocationService locationService;

    setUp(() async {
      fakePlatform = FakeGeolocatorPlatform();
      locationService = DeviceLocationService(platform: fakePlatform);
      await locationService.resetLocationEnabled();
    });

    testWidgets(
        'Tapping Enable Location requests permission, marks enabled, and navigates',
        (tester) async {
      fakePlatform.serviceEnabled = true;
      fakePlatform.permissionStatus = LocationPermission.denied;
      fakePlatform.onRequestPermission = () async {
        fakePlatform.permissionStatus = LocationPermission.whileInUse;
        return LocationPermission.whileInUse;
      };
      fakePlatform.currentPosition = Position(
        latitude: 13.0827,
        longitude: 80.2707,
        timestamp: DateTime.now(),
        accuracy: 4.0,
        altitude: 10.0,
        altitudeAccuracy: 1.0,
        heading: 0.0,
        headingAccuracy: 1.0,
        speed: 0.0,
        speedAccuracy: 0.0,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: LocationPermissionScreen(locationService: locationService),
          routes: {
            '/home': (context) => const Scaffold(body: Text('Home Screen')),
          },
        ),
      );
      await tester.pumpAndSettle();

      // Verify initial UI elements
      expect(find.text('Enable Location'), findsNWidgets(2));
      expect(find.text('Track your runs with GPS'), findsOneWidget);

      // Tap Enable Location button
      final enableBtn = find.widgetWithText(ElevatedButton, 'Enable Location');
      expect(enableBtn, findsOneWidget);
      await tester.ensureVisible(enableBtn);
      await tester.pumpAndSettle();
      await tester.tap(enableBtn);
      await tester.pump();

      // Verify checking / verified feedback
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      // Verify navigation to /home occurred after GPS verification
      expect(find.text('Home Screen'), findsOneWidget);
      expect(await locationService.hasLocationBeenEnabled(), true);
    });

    testWidgets(
        'LocationPermissionScreen does not render enable page and redirects to home if location was already enabled',
        (tester) async {
      // Mark location as enabled once
      await locationService.markLocationEnabled();

      await tester.pumpWidget(
        MaterialApp(
          home: LocationPermissionScreen(locationService: locationService),
          routes: {
            '/home': (context) =>
                const Scaffold(body: Text('Home Screen Bypassed')),
          },
        ),
      );
      await tester.pumpAndSettle();

      // Should automatically navigate straight to /home without showing checklist
      expect(find.text('Home Screen Bypassed'), findsOneWidget);
      expect(find.text('Track your runs with GPS'), findsNothing);
    });

    testWidgets(
        'ProfileSetupScreen does not push location-permission and navigates directly to /home if location already enabled',
        (tester) async {
      // Mark location as enabled once
      await locationService.markLocationEnabled();

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/app/color-palette') {
          return http.Response(
            jsonEncode({
              'colors': [
                {'name': 'Neon Cyan', 'hex': '#00E5FF'}
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path.contains('/auth/check-username')) {
          return http.Response(
            jsonEncode({
              'username': 'speedy_runner',
              'available': true,
              'message': 'Username is available',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/users/identity') {
          return http.Response(
            jsonEncode({
              'user_id': '1',
              'username': 'speedy_runner',
              'territory_color': '#00E5FF',
              'message': 'Identity updated successfully',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 200);
      });

      final authService = AuthService(
        client: ApiClient(
          httpClient: mockClient,
          tokenStore: InMemoryTokenStore('test_token_123'),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ProfileSetupScreen(authService: authService),
          routes: {
            '/home': (context) =>
                const Scaffold(body: Text('Direct Home Page')),
            '/location-permission': (context) =>
                const Scaffold(body: Text('Should Not Be Pushed')),
          },
        ),
      );
      await tester.pumpAndSettle();

      // Enter username (the only text field; display name isn't editable via the API)
      final usernameField = find.byType(TextFormField).at(0);
      await tester.enterText(usernameField, 'speedy_runner');

      // Wait for username debounce
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      final continueBtn = find.widgetWithText(ElevatedButton, 'Continue');
      await tester.ensureVisible(continueBtn);
      await tester.pumpAndSettle();
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Verifies it went directly to /home and did NOT push /location-permission
      expect(find.text('Direct Home Page'), findsOneWidget);
      expect(find.text('Should Not Be Pushed'), findsNothing);
    });

    testWidgets(
        'ProfileSetupScreen pushes /location-permission if location is NOT yet enabled',
        (tester) async {
      await locationService.resetLocationEnabled();

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/app/color-palette') {
          return http.Response(
            jsonEncode({
              'colors': [
                {'name': 'Neon Cyan', 'hex': '#00E5FF'}
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path.contains('/auth/check-username')) {
          return http.Response(
            jsonEncode({
              'username': 'speedy_runner',
              'available': true,
              'message': 'Username is available',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/users/identity') {
          return http.Response(
            jsonEncode({
              'user_id': '1',
              'username': 'speedy_runner',
              'territory_color': '#00E5FF',
              'message': 'Identity updated successfully',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 200);
      });

      final authService = AuthService(
        client: ApiClient(
          httpClient: mockClient,
          tokenStore: InMemoryTokenStore('test_token_123'),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ProfileSetupScreen(authService: authService),
          routes: {
            '/home': (context) =>
                const Scaffold(body: Text('Direct Home Page')),
            '/location-permission': (context) =>
                const Scaffold(body: Text('Location Permission Pushed')),
          },
        ),
      );
      await tester.pumpAndSettle();

      // Enter username (the only text field; display name isn't editable via the API)
      final usernameField = find.byType(TextFormField).at(0);
      await tester.enterText(usernameField, 'speedy_runner');

      // Wait for username debounce
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      final continueBtn = find.widgetWithText(ElevatedButton, 'Continue');
      await tester.ensureVisible(continueBtn);
      await tester.pumpAndSettle();
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Verifies /location-permission is pushed when not yet enabled
      expect(find.text('Location Permission Pushed'), findsOneWidget);
      expect(find.text('Direct Home Page'), findsNothing);
    });

    testWidgets(
        'Location services disabled shows alert dialog with settings button',
        (tester) async {
      fakePlatform.serviceEnabled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: LocationPermissionScreen(locationService: locationService),
        ),
      );
      await tester.pumpAndSettle();

      final enableBtn = find.widgetWithText(ElevatedButton, 'Enable Location');
      await tester.ensureVisible(enableBtn);
      await tester.pumpAndSettle();
      await tester.tap(enableBtn);
      await tester.pumpAndSettle();

      expect(find.text('Location Services Disabled'), findsOneWidget);
      expect(find.text('Open Settings'), findsOneWidget);

      await tester.tap(find.text('Open Settings'));
      await tester.pumpAndSettle();
      expect(fakePlatform.locationSettingsOpened, true);
    });

    testWidgets(
        'Reopening app restores cached GPS position from secure storage into DeviceLocationService',
        (tester) async {
      const storage = FlutterSecureStorage();
      await storage.write(key: 'location_enabled_once', value: 'true');
      await storage.write(key: 'last_known_latitude', value: '12.9716');
      await storage.write(key: 'last_known_longitude', value: '77.5946');

      // Emulate fresh cold startup (reset in-memory static state)
      final restored = await locationService.restoreLastKnownPosition();
      expect(restored, isNotNull);
      expect(restored!.latitude, 12.9716);
      expect(restored.longitude, 77.5946);
      expect(locationService.currentPosition?.latitude, 12.9716);
      expect(locationService.currentPosition?.longitude, 77.5946);
    });

    testWidgets(
        'HomeMapScreen on reopen syncs live GPS position from device instead of static location',
        (tester) async {
      await locationService.markLocationEnabled();
      fakePlatform.permissionStatus = LocationPermission.whileInUse;
      fakePlatform.currentPosition = Position(
        latitude: 12.9716,
        longitude: 77.5946,
        timestamp: DateTime.now(),
        accuracy: 3.0,
        altitude: 900.0,
        altitudeAccuracy: 1.0,
        heading: 0.0,
        headingAccuracy: 1.0,
        speed: 0.0,
        speedAccuracy: 0.0,
      );

      final backend = FakeBackend();
      await tester.pumpWidget(
        MaterialApp(
          home: HomeMapScreen(
            locationService: locationService,
            territoriesService: TerritoriesService(client: backend.apiClient()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The live device position (not the static Chennai fallback) is used
      // to query the home map.
      expect(locationService.currentPosition?.latitude, 12.9716);
      final req = backend.requestsTo('GET', '/api/v1/map/home').last;
      expect(req.url.queryParameters['lat'], '12.9716');
      expect(req.url.queryParameters['lng'], '77.5946');
      expect(find.byKey(const Key('recenter_gps_fab')), findsOneWidget);
    });
  });
}
