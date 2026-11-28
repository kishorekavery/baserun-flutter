import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/core/widgets/osm_turf_map.dart';
import 'package:run_to_claim/data/models/home_map_territory.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/pedometer_service.dart';
import 'package:run_to_claim/data/services/route_proximity_service.dart';
import 'package:run_to_claim/data/services/runs_service.dart';
import 'package:run_to_claim/features/run/run_in_progress_screen.dart';
import 'package:run_to_claim/features/run/run_models.dart';

import '../helpers/fake_backend.dart';

HomeMapTerritory territory(int id, String name, String wkt) => HomeMapTerritory(
      id: id,
      name: name,
      ownerId: '$id',
      ownerUsername: 'owner$id',
      ownerColor: '#00E5FF',
      areaKm2: 1,
      polygonWkt: wkt,
      isUserTerritory: false,
      isClubTerritory: false,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final marina = territory(1, 'Marina Beach (North)', FakeBackend.marinaWkt);
  final annaNagar =
      territory(2, 'Anna Nagar Central', FakeBackend.annaNagarWkt);

  group('RouteProximityService', () {
    late RouteProximityService proximityService;

    setUp(() {
      proximityService = RouteProximityService()..reset();
    });

    test('Geo.metersBetween gives an accurate great-circle distance', () {
      // Marina Beach (13.0827, 80.2820) to Anna Nagar (13.0850, 80.2100) ~ 7.8 km
      final dist = Geo.metersBetween(
              const LatLng(13.0827, 80.2820), const LatLng(13.0850, 80.2100)) /
          1000;
      expect(dist, greaterThan(7.0));
      expect(dist, lessThan(9.0));
    });

    test('identifyNearestRoute picks the closest backend territory', () {
      final atMarina = proximityService.identifyNearestRoute(
        13.0830,
        80.2710,
        territories: [marina, annaNagar],
      );
      expect(atMarina?.territoryId, 1);
      expect(atMarina?.distanceKm, lessThan(0.05));
      expect(
          atMarina?.targetDistanceKm, greaterThan(4)); // perimeter of the box

      final atAnnaNagar = proximityService.identifyNearestRoute(
        13.0900,
        80.2050,
        territories: [marina, annaNagar],
      );
      expect(atAnnaNagar?.territoryId, 2);
    });

    test('identifyNearestRoute returns null outside the suggestion radius', () {
      // Bengaluru is ~290 km from either Chennai territory.
      final route = proximityService.identifyNearestRoute(
        12.9716,
        77.5946,
        territories: [marina, annaNagar],
      );
      expect(route, isNull);
      expect(proximityService.currentIdentifiedRoute, isNull);
    });

    test(
        'identifyNearestRoute returns null without territories (no hardcoded routes)',
        () {
      expect(proximityService.identifyNearestRoute(13.0827, 80.2820), isNull);
    });

    test('startProximityMonitoring emits near/far state', () async {
      final sensorController = StreamController<int>();
      proximityService.setMockSensorStream(sensorController.stream);
      final states = <bool>[];
      final sub = proximityService.proximityStateStream.listen(states.add);

      proximityService.startProximityMonitoring();
      sensorController.add(1);
      await pumpEventQueue();
      expect(proximityService.isNear, isTrue);

      sensorController.add(0);
      await pumpEventQueue();
      expect(proximityService.isNear, isFalse);
      expect(states, [true, false]);

      await sub.cancel();
      await sensorController.close();
    });

    test('connector runs from the runner to the closest boundary point', () {
      const userLat = 13.0700;
      const userLng = 80.2600;
      final route = proximityService.identifyNearestRoute(
        userLat,
        userLng,
        territories: [marina],
      )!;

      expect(route.connectorPath.first, const LatLng(userLat, userLng));
      expect(route.pathPoints, contains(route.connectorPath.last));
      expect(route.distanceKm, greaterThan(0.0));
    });

    test('fetchMapboxWalkingRoute decodes GeoJSON coordinates', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.host, 'api.mapbox.com');
        expect(request.url.path, contains('/directions/v5/mapbox/walking/'));
        return http.Response(
          jsonEncode({
            'routes': [
              {
                'geometry': {
                  'coordinates': [
                    [80.2600, 13.0700],
                    [80.2700, 13.0750],
                    [80.2820, 13.0827],
                  ],
                },
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final points = await proximityService.fetchMapboxWalkingRoute(
        startLat: 13.0700,
        startLng: 80.2600,
        targetPoint: const LatLng(13.0827, 80.2820),
        client: mockClient,
      );

      expect(points.length, 3);
      expect(points.first, const LatLng(13.0700, 80.2600));
      expect(points.last, const LatLng(13.0827, 80.2820));
    });

    test('fetchMapboxWalkingRoute returns [] on API failure', () async {
      final mockClient = MockClient((_) async => http.Response('nope', 401));
      final points = await proximityService.fetchMapboxWalkingRoute(
        startLat: 13.07,
        startLng: 80.26,
        targetPoint: const LatLng(13.08, 80.28),
        client: mockClient,
      );
      expect(points, isEmpty);
    });
  });

  group('Map & run screen integration', () {
    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      RouteProximityService().reset();
    });

    testWidgets('OsmTurfMap renders START flag and distance badge',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OsmTurfMap(
              userLocation: LatLng(13.0700, 80.2600),
              connectorRoutePoints: [
                LatLng(13.0700, 80.2600),
                LatLng(13.0760, 80.2710),
                LatLng(13.0827, 80.2820),
              ],
              routePoints: [
                LatLng(13.0827, 80.2820),
                LatLng(13.0860, 80.2835),
                LatLng(13.0900, 80.2850),
                LatLng(13.0827, 80.2820),
              ],
              distanceToTraceKm: 1.25,
              autoFitBounds: true,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('START'), findsOneWidget);
      expect(find.text('1.3 km away'), findsOneWidget);
    });

    testWidgets('OsmTurfMap draws no placeholder territories or labels',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: OsmTurfMap())),
      );
      await tester.pump();

      expect(find.textContaining('Marina Beach'), findsNothing);
      expect(find.text('START'), findsNothing);
    });

    testWidgets('OsmTurfMap reports taps on territories', (tester) async {
      int? tapped;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OsmTurfMap(
              initialCenter: const LatLng(13.0882, 80.2762),
              initialZoom: 13,
              territories: [marina],
              showControls: false,
              onTerritoryTapped: (id) => tapped = id,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tapAt(tester.getCenter(find.byType(OsmTurfMap)));
      await tester.pump(const Duration(milliseconds: 500));

      expect(tapped, 1);
    });

    testWidgets('RunInProgressScreen enters pocket mode and locks when covered',
        (tester) async {
      final sensorController = StreamController<int>.broadcast();
      final proximity = RouteProximityService()
        ..setMockSensorStream(sensorController.stream);
      final geo = FakeGeolocatorPlatform();

      await tester.pumpWidget(
        MaterialApp(
          home: RunInProgressScreen(
            args: const RunStartArgs(
              activityId: 'act_test_1',
              title: 'Marina Beach Morning Loop',
            ),
            proximityService: proximity,
            runsService: RunsService(client: FakeBackend().apiClient()),
            locationService: DeviceLocationService(platform: geo),
            pedometerService:
                PedometerService(rawStepStream: const Stream.empty()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Marina Beach Morning Loop'), findsOneWidget);
      expect(find.text('POCKET'), findsNothing);

      // Sensor events hop through two broadcast streams before the UI.
      sensorController.add(1);
      await tester.pump();
      await tester.pump();
      expect(find.text('POCKET'), findsOneWidget);
      expect(find.byKey(const Key('run_unlock_overlay')), findsOneWidget);

      sensorController.add(0);
      await tester.pump();
      await tester.pump();
      expect(find.text('POCKET'), findsNothing);

      await sensorController.close();
    });
  });
}
