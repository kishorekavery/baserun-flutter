import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/data/models/gps_point.dart';
import 'package:run_to_claim/data/services/runs_service.dart';
import 'package:run_to_claim/features/run/run_tracker.dart';

import '../helpers/fake_backend.dart';

void main() {
  late FakeBackend backend;
  late RunTracker tracker;
  final t0 = DateTime.utc(2026, 10, 23, 6, 30);

  GpsPoint fix(double lat, double lng, int seconds,
          {double accuracy = 5, double? altitude}) =>
      GpsPoint(
        latitude: lat,
        longitude: lng,
        timestamp: t0.add(Duration(seconds: seconds)),
        accuracy: accuracy,
        altitude: altitude,
      );

  setUp(() {
    backend = FakeBackend();
    tracker = RunTracker(
      activityId: 'act_test_1',
      runs: RunsService(client: backend.apiClient()),
      clock: () => t0,
    );
  });

  tearDown(() => tracker.dispose());

  test('starts at zero and never invents distance', () {
    for (var i = 0; i < 60; i++) {
      tracker.tick();
    }
    expect(tracker.activeSeconds, 60);
    expect(tracker.distanceKm, 0);
    expect(tracker.points, isEmpty);
  });

  test('accumulates real movement', () {
    tracker.addFix(fix(13.0827, 80.2820, 0));
    tracker.addFix(fix(13.0836, 80.2820, 30)); // ~100 m north
    expect(tracker.distanceKm, closeTo(0.100, 0.002));
    expect(tracker.startLocation, const LatLng(13.0827, 80.2820));
  });

  test('base is the first accurate fix, not an earlier inaccurate one', () {
    tracker.addFix(fix(13.1100, 80.3000, 0, accuracy: 300)); // cached/cold fix
    tracker.addFix(fix(13.0827, 80.2820, 5));
    expect(tracker.startLocation, const LatLng(13.0827, 80.2820));
    expect(tracker.hasLeftBase, isFalse);
  });

  test('rejects inaccurate fixes, jitter and teleports', () {
    tracker.addFix(fix(13.0827, 80.2820, 0));
    expect(tracker.addFix(fix(13.0836, 80.2820, 30, accuracy: 80)), isFalse);
    expect(tracker.addFix(fix(13.08271, 80.2820, 31)), isFalse); // ~1 m
    expect(tracker.addFix(fix(13.0927, 80.2820, 32)), isFalse); // 1.1 km in 1 s
    expect(tracker.distanceKm, 0);
    expect(tracker.points, hasLength(1));
  });

  test('does not count distance covered while paused', () {
    tracker.addFix(fix(13.0827, 80.2820, 0));
    tracker.pause();
    tracker.tick();
    expect(tracker.addFix(fix(13.0836, 80.2820, 30)), isFalse);
    tracker.resume();
    // First fix after resume re-anchors without adding the gap.
    tracker.addFix(fix(13.0845, 80.2820, 600));
    expect(tracker.distanceKm, 0);
    tracker.addFix(fix(13.0854, 80.2820, 630));
    expect(tracker.distanceKm, closeTo(0.100, 0.002));
    expect(tracker.activeSeconds, 0);
  });

  test('detects a closed loop and computes its area', () {
    final loop = [
      [13.0827, 80.2820],
      [13.0836, 80.2820],
      [13.0845, 80.2820],
      [13.0845, 80.2829],
      [13.0836, 80.2829],
      [13.0827, 80.2829],
    ];
    for (var i = 0; i < loop.length; i++) {
      tracker.addFix(fix(loop[i][0], loop[i][1], i * 30));
    }
    expect(tracker.hasLeftBase, isTrue);
    expect(tracker.isLoopClosed, isFalse); // still ~97 m away

    tracker.addFix(fix(13.08272, 80.28202, 180));
    expect(tracker.isLoopClosed, isTrue);
    // ~200 m x ~97 m rectangle
    expect(tracker.areaKm2, closeTo(0.0195, 0.003));
  });

  test('a short wiggle near the start is not a loop', () {
    tracker.addFix(fix(13.0827, 80.2820, 0));
    tracker.addFix(fix(13.0830, 80.2820, 10)); // 33 m
    tracker.addFix(fix(13.0827, 80.2820, 20));
    expect(tracker.hasLeftBase, isFalse);
    expect(tracker.isLoopClosed, isFalse);
  });

  test('counts sustained climbs but ignores altitude noise', () {
    var lat = 13.0827;
    for (var i = 0; i < 40; i++) {
      lat += 0.00005; // ~5.5 m steps
      final noise = i.isEven ? 0.8 : -0.8;
      tracker.addFix(fix(lat, 80.2820, i * 3, altitude: 10 + i * 0.5 + noise));
    }
    // Truth is ~19.5 m of climb; the smoother lags so allow a margin.
    expect(tracker.elevationGainM, inInclusiveRange(12, 22));
  });

  test('estimates steps from distance until the pedometer reports', () {
    tracker.addFix(fix(13.0827, 80.2820, 0));
    tracker.addFix(fix(13.0836, 80.2820, 30));
    expect(tracker.hasHardwareSteps, isFalse);
    expect(tracker.steps, closeTo(133, 3));
    tracker.setHardwareSteps(150);
    expect(tracker.steps, 150);
  });

  test('flushes telemetry and retries after a failure', () async {
    var fail = true;
    backend.on('POST /api/v1/runs/act_test_1/telemetry', (r) {
      if (fail) return FakeBackend.json({'detail': 'down'}, 503);
      return FakeBackend.json({
        'status': 'success',
        'message': 'ok',
        'saved_points': 2,
        'total_received': 2,
      });
    });

    tracker.addFix(fix(13.0827, 80.2820, 0));
    tracker.addFix(fix(13.0836, 80.2820, 30));
    await tracker.flushTelemetry();
    expect(tracker.pendingTelemetry, 2);

    // Backs off instead of hammering the server on every new fix.
    tracker.addFix(fix(13.0845, 80.2820, 60));
    await tracker.flushTelemetry();
    expect(backend.requestsTo('POST', '/api/v1/runs/act_test_1/telemetry'),
        hasLength(1));

    fail = false;
    await tracker.flushTelemetry(force: true);
    expect(tracker.pendingTelemetry, 0);

    final sent = backend.lastBody('POST', '/api/v1/runs/act_test_1/telemetry');
    // user_id is a UUID in the backend schema; identity comes from the token.
    expect(sent.containsKey('user_id'), isFalse);
    expect(sent['points'], hasLength(3));
    expect((sent['points'] as List).first['timestamp'],
        '2026-10-23T06:30:00.000Z');
    expect((sent['points'] as List).first['accuracy'], 5);
  });

  test('reports GPS signal quality', () {
    expect(tracker.signal, GpsSignal.searching);
    tracker.addFix(fix(13.0827, 80.2820, 0, accuracy: 5));
    expect(tracker.signal, GpsSignal.good);
    tracker.addFix(fix(13.0836, 80.2820, 30, accuracy: 25));
    expect(tracker.signal, GpsSignal.weak);
  });
}
