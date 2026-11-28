import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/core/widgets/osm_turf_map.dart';
import 'package:run_to_claim/data/models/home_map_territory.dart';
import 'package:run_to_claim/data/services/heading_service.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../helpers/fake_backend.dart';

double deg(double? rad) => rad! * 180 / math.pi;

/// Device-frame magnetic field for a phone lying flat whose top edge points
/// [headingDeg] clockwise from magnetic north (northern-hemisphere dip).
List<double> flatField(double headingDeg) {
  final h = headingDeg * math.pi / 180;
  const horizontal = 30.0, down = -40.0;
  // North expressed in device axes: y is the top edge, x the right edge.
  return [-horizontal * math.sin(h), horizontal * math.cos(h), down];
}

void main() {
  group('tiltCompensatedHeading', () {
    for (final h in [0.0, 45.0, 90.0, 180.0, 270.0, 315.0]) {
      test('flat phone facing $h°', () {
        final m = flatField(h);
        final r = HeadingService.tiltCompensatedHeading(
          gx: 0,
          gy: 0,
          gz: 9.81,
          mx: m[0],
          my: m[1],
          mz: m[2],
        );
        expect(deg(r), closeTo(h, 0.5));
      });
    }

    test('tilting the phone toward the face does not change heading', () {
      // Facing east, pitched 40° up (gravity partly along -y... rotate about x).
      final m = flatField(90);
      const pitch = 40 * math.pi / 180;
      double rotY(double y, double z) =>
          y * math.cos(pitch) - z * math.sin(pitch);
      double rotZ(double y, double z) =>
          y * math.sin(pitch) + z * math.cos(pitch);
      final r = HeadingService.tiltCompensatedHeading(
        gx: 0,
        gy: rotY(0, 9.81),
        gz: rotZ(0, 9.81),
        mx: m[0],
        my: rotY(m[1], m[2]),
        mz: rotZ(m[1], m[2]),
      );
      expect(deg(r), closeTo(90, 0.5));
    });

    test('degenerate input returns null', () {
      expect(
        HeadingService.tiltCompensatedHeading(
            gx: 0, gy: 0, gz: 0, mx: 1, my: 1, mz: 1),
        isNull,
      );
    });
  });

  group('fusion', () {
    late StreamController<AccelerometerEvent> acc;
    late StreamController<GyroscopeEvent> gyro;
    late StreamController<MagnetometerEvent> mag;
    late StreamController<dynamic> pos;
    late HeadingService service;
    late DateTime now;
    final t0 = DateTime(2026, 10, 24);
    final readings = <HeadingReading>[];
    StreamSubscription<HeadingReading>? sub;

    setUp(() {
      acc = StreamController.broadcast();
      gyro = StreamController.broadcast();
      mag = StreamController.broadcast();
      pos = StreamController.broadcast();
      now = t0;
      readings.clear();
      service = HeadingService(
        accelerometer: acc.stream,
        gyroscope: gyro.stream,
        magnetometer: mag.stream,
        positions: pos.stream.cast(),
        clock: () => now,
      );
      sub = service.headings.listen(readings.add);
    });

    tearDown(() async {
      await sub?.cancel();
    });

    void flat() => service.onAccelerometer(AccelerometerEvent(0, 0, 9.81, t0));
    void compass(double h, {double scale = 1}) {
      final m = flatField(h);
      service.onMagnetometer(
          MagnetometerEvent(m[0] * scale, m[1] * scale, m[2] * scale, t0));
    }

    void tick() => now = now.add(const Duration(milliseconds: 100));

    test('starts sensors on listen and stops them on cancel', () async {
      await pumpEventQueue();
      expect(acc.hasListener && gyro.hasListener && mag.hasListener, isTrue);
      await sub!.cancel();
      sub = null;
      expect(acc.hasListener || gyro.hasListener || mag.hasListener, isFalse);
    });

    test('compass alone gives the heading', () {
      flat();
      compass(120);
      expect(service.latest!.degrees, closeTo(120, 1));
      expect(service.latest!.source, HeadingSource.compass);
      expect(service.latest!.needsCalibration, isFalse);
    });

    test('gyroscope tracks a turn before the compass catches up', () {
      flat();
      compass(0);
      // Turn clockwise (negative z rate) at 90°/s for 0.5 s at 50 Hz.
      var t = t0;
      service.onGyroscope(GyroscopeEvent(0, 0, 0, t));
      for (var i = 0; i < 25; i++) {
        t = t.add(const Duration(milliseconds: 20));
        tick();
        service.onGyroscope(GyroscopeEvent(0, 0, -math.pi / 2, t));
      }
      expect(service.latest!.degrees, closeTo(45, 2.5));
      expect(service.latest!.source, HeadingSource.fused);
    });

    test('compass corrects gyroscope drift', () {
      flat();
      compass(0);
      var t = t0;
      service.onGyroscope(GyroscopeEvent(0, 0, 0, t));
      // A biased gyro (0.05 rad/s ≈ 3°/s) for 30 s, compass steady on north.
      for (var i = 0; i < 1500; i++) {
        t = t.add(const Duration(milliseconds: 20));
        tick();
        service.onGyroscope(GyroscopeEvent(0, 0, 0.05, t));
        compass(0);
      }
      // Uncorrected this would have drifted ~86°; it stays within a few.
      final d = service.latest!.degrees;
      final err = math.min(d, 360 - d);
      expect(err, lessThan(4));
    });

    test('flags magnetic interference', () {
      flat();
      compass(10, scale: 4); // ~200 µT, e.g. next to a speaker magnet
      expect(service.latest!.needsCalibration, isTrue);
    });

    test('falls back to GPS course when there is no compass', () {
      service.onPosition(fakePosition(13.08, 80.27, heading: 135, speed: 3));
      expect(service.latest!.source, HeadingSource.gps);
      expect(service.latest!.degrees, closeTo(135, 0.01));
    });

    test('ignores GPS course when standing still or when the compass works',
        () {
      service.onPosition(fakePosition(13.08, 80.27, heading: 135, speed: 0.3));
      expect(service.latest, isNull);
      flat();
      compass(20);
      tick();
      service.onPosition(fakePosition(13.08, 80.27, heading: 200, speed: 4));
      expect(service.latest!.degrees, closeTo(20, 1));
    });

    test('throttles tiny changes', () {
      flat();
      compass(50);
      final first = service.latest;
      tick();
      compass(50.5);
      expect(identical(service.latest, first), isTrue);
    });
  });

  group('map', () {
    testWidgets('beam appears and heading-up mode can be toggled',
        (tester) async {
      final headings = StreamController<AccelerometerEvent>();
      final mag = StreamController<MagnetometerEvent>();
      final service = HeadingService(
        accelerometer: headings.stream,
        gyroscope: const Stream.empty(),
        magnetometer: mag.stream,
        positions: const Stream.empty(),
      );
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: OsmTurfMap(
            userLocation: const LatLng(13.0827, 80.2707),
            showHeading: true,
            headingService: service,
          ),
        ),
      ));
      await tester.pump();
      expect(find.byKey(const Key('user_heading_beam')), findsNothing);

      headings.add(AccelerometerEvent(0, 0, 9.81, DateTime(2026)));
      final m = flatField(90);
      mag.add(MagnetometerEvent(m[0], m[1], m[2], DateTime(2026)));
      await tester.pump();
      await tester.pump();

      final beam =
          tester.widget<Transform>(find.byKey(const Key('user_heading_beam')));
      final angle =
          math.atan2(beam.transform.entry(1, 0), beam.transform.entry(0, 0));
      expect(angle * 180 / math.pi, closeTo(90, 1));

      await tester.tap(find.byKey(const Key('heading_mode_button')));
      await tester.pump();
      expect(find.byTooltip('Back to north-up'), findsOneWidget);
    });

    testWidgets('heading updates do not rebuild the territory layer',
        (tester) async {
      final acc = StreamController<AccelerometerEvent>();
      final mag = StreamController<MagnetometerEvent>();
      final service = HeadingService(
        accelerometer: acc.stream,
        gyroscope: const Stream.empty(),
        magnetometer: mag.stream,
        positions: const Stream.empty(),
      );
      Widget map(List<HomeMapTerritory> territories) => MaterialApp(
            home: Scaffold(
              body: OsmTurfMap(
                userLocation: const LatLng(13.0827, 80.2707),
                territories: territories,
                showHeading: true,
                headingService: service,
              ),
            ),
          );
      final territories = [
        HomeMapTerritory.fromJson(const {
          'id': 1,
          'name': 'Marina',
          'owner_color': '#00E5FF',
          'polygon_wkt': FakeBackend.marinaWkt,
        }),
      ];
      await tester.pumpWidget(map(territories));
      await tester.pump();
      final before = tester.widget(find.byType(PolygonLayer<int>));

      acc.add(AccelerometerEvent(0, 0, 9.81, DateTime(2026)));
      for (final h in [10.0, 40.0, 80.0]) {
        final m = flatField(h);
        mag.add(MagnetometerEvent(m[0], m[1], m[2], DateTime(2026)));
        await tester.pump();
        await tester.pump();
      }
      expect(find.byKey(const Key('user_heading_beam')), findsOneWidget);
      expect(identical(tester.widget(find.byType(PolygonLayer<int>)), before),
          isTrue);

      // New territory data does rebuild it.
      await tester.pumpWidget(map(List.of(territories)));
      expect(identical(tester.widget(find.byType(PolygonLayer<int>)), before),
          isFalse);
    });

    testWidgets('rotate(-heading) puts the facing direction at the top',
        (tester) async {
      // Guards the sign convention used by heading-up mode.
      final controller = MapController();
      await tester.pumpWidget(MaterialApp(
        home: FlutterMap(
          mapController: controller,
          options: const MapOptions(
              initialCenter: LatLng(13.08, 80.27), initialZoom: 15),
          children: const [],
        ),
      ));
      await tester.pump();
      controller.rotate(-90); // facing east
      await tester.pump();
      final center =
          controller.camera.latLngToScreenOffset(const LatLng(13.08, 80.27));
      final east =
          controller.camera.latLngToScreenOffset(const LatLng(13.08, 80.275));
      expect(east.dy, lessThan(center.dy - 50));
      expect((east.dx - center.dx).abs(), lessThan(5));
    });
  });
}
