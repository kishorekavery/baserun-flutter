import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';

/// How a heading reading was produced.
enum HeadingSource { fused, compass, gps }

class HeadingReading {
  const HeadingReading({
    required this.degrees,
    required this.source,
    this.needsCalibration = false,
  });

  /// Clockwise from north, 0..360. Sensor headings are relative to magnetic
  /// north; GPS headings to true north.
  final double degrees;
  final HeadingSource source;

  /// The magnetic field is far from Earth's (~25–65 µT), e.g. near metal or
  /// an uncalibrated sensor, so the compass may be off.
  final bool needsCalibration;
}

/// Device heading from a gyroscope + tilt-compensated compass fusion.
///
/// The gyroscope gives smooth, low-latency turn rates but drifts over time;
/// the magnetometer gives absolute north but is noisy. A complementary filter
/// integrates the gyro's rotation about the gravity axis and continuously
/// pulls the result toward the compass. Without a magnetometer it falls back
/// to the GPS course while the runner is moving.
///
/// Sensors only run while someone listens to [headings].
class HeadingService {
  HeadingService({
    Stream<AccelerometerEvent>? accelerometer,
    Stream<GyroscopeEvent>? gyroscope,
    Stream<MagnetometerEvent>? magnetometer,
    Stream<Position>? positions,
    DateTime Function()? clock,
  })  : _clock = clock ?? DateTime.now,
        _accelerometerSource = accelerometer,
        _gyroscopeSource = gyroscope,
        _magnetometerSource = magnetometer,
        _positionsSource = positions {
    _controller = StreamController<HeadingReading>.broadcast(
      onListen: _start,
      onCancel: _stop,
    );
  }

  /// Shared instance used by the maps. Replaceable so tests (which have no
  /// sensor platform channels) can install fake streams.
  static HeadingService instance = HeadingService();

  /// Weight of the compass correction per magnetometer sample (~50 Hz gives a
  /// time constant of roughly one second).
  static const double compassGain = 0.03;

  /// Minimum change before a new reading is emitted, to avoid map churn.
  static const double emitThresholdDeg = 1.5;
  static const Duration minEmitInterval = Duration(milliseconds: 66);

  /// GPS course is only meaningful when actually moving.
  static const double minGpsSpeedMps = 1.5;

  final DateTime Function() _clock;
  final Stream<AccelerometerEvent>? _accelerometerSource;
  final Stream<GyroscopeEvent>? _gyroscopeSource;
  final Stream<MagnetometerEvent>? _magnetometerSource;
  final Stream<Position>? _positionsSource;
  late final StreamController<HeadingReading> _controller;
  final List<StreamSubscription<dynamic>> _subs = [];

  // Low-pass gravity vector in device coordinates.
  double _gx = 0, _gy = 0, _gz = 0;
  bool _hasGravity = false;

  double? _fused; // radians, 0..2π
  DateTime? _lastGyroAt;
  DateTime? _lastCompassAt;
  bool _needsCalibration = false;

  HeadingReading? _lastEmitted;
  DateTime? _lastEmitAt;

  Stream<HeadingReading> get headings => _controller.stream;
  HeadingReading? get latest => _lastEmitted;

  void _start() {
    const rate = SensorInterval.gameInterval;
    void listen<T>(Stream<T> s, void Function(T) onData) {
      _subs.add(s.listen(onData, onError: (Object e) {
        debugPrint('HeadingService: sensor unavailable: $e');
      }, cancelOnError: false));
    }

    try {
      listen(
          _accelerometerSource ??
              accelerometerEventStream(samplingPeriod: rate),
          onAccelerometer);
      listen(_gyroscopeSource ?? gyroscopeEventStream(samplingPeriod: rate),
          onGyroscope);
      listen(
          _magnetometerSource ?? magnetometerEventStream(samplingPeriod: rate),
          onMagnetometer);
    } catch (e) {
      debugPrint('HeadingService: motion sensors not supported: $e');
    }
    listen(
        _positionsSource ?? DeviceLocationService().positionStream, onPosition);
  }

  void _stop() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _fused = null;
    _lastGyroAt = null;
    _hasGravity = false;
  }

  @visibleForTesting
  void onAccelerometer(AccelerometerEvent e) {
    if (!_hasGravity) {
      _gx = e.x;
      _gy = e.y;
      _gz = e.z;
      _hasGravity = true;
      return;
    }
    // Low-pass to isolate gravity from footstrike/arm-swing acceleration.
    const a = 0.1;
    _gx += a * (e.x - _gx);
    _gy += a * (e.y - _gy);
    _gz += a * (e.z - _gz);
  }

  @visibleForTesting
  void onGyroscope(GyroscopeEvent e) {
    final last = _lastGyroAt;
    _lastGyroAt = e.timestamp;
    if (last == null || _fused == null || !_hasGravity) return;
    final dt = e.timestamp.difference(last).inMicroseconds / 1e6;
    if (dt <= 0 || dt > 0.5) return; // gap (backgrounded) — wait for compass

    final g = math.sqrt(_gx * _gx + _gy * _gy + _gz * _gz);
    if (g < 1e-3) return;
    // Turn rate about the vertical axis. Counter-clockwise (seen from above)
    // is positive for the gyro but decreases a clockwise-from-north heading.
    final yawRate = (e.x * _gx + e.y * _gy + e.z * _gz) / g;
    _fused = _wrap(_fused! - yawRate * dt);
    _emit(HeadingSource.fused);
  }

  @visibleForTesting
  void onMagnetometer(MagnetometerEvent e) {
    if (!_hasGravity) return;
    final compass = tiltCompensatedHeading(
      gx: _gx,
      gy: _gy,
      gz: _gz,
      mx: e.x,
      my: e.y,
      mz: e.z,
    );
    if (compass == null) return;

    final field = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
    _needsCalibration = field < 20 || field > 75;
    // Sensor timestamps are uptime-based on Android, so use the wall clock.
    _lastCompassAt = _clock();

    if (_fused == null) {
      _fused = compass;
    } else {
      // Pull toward the compass along the shortest arc. Correct faster when
      // there is no gyro to smooth things.
      final gain = _lastGyroAt == null ? 0.2 : compassGain;
      _fused = _wrap(_fused! + gain * _shortestDelta(_fused!, compass));
    }
    _emit(_lastGyroAt == null ? HeadingSource.compass : HeadingSource.fused);
  }

  @visibleForTesting
  void onPosition(Position p) {
    // Only use GPS course when the device compass isn't available.
    final compassFresh = _lastCompassAt != null &&
        _clock().difference(_lastCompassAt!).inSeconds < 3;
    if (compassFresh) return;
    if (p.speed < minGpsSpeedMps || p.heading < 0 || p.heading.isNaN) return;
    _fused = _wrap(p.heading * math.pi / 180);
    _emit(HeadingSource.gps);
  }

  /// Heading of the device's top edge from a gravity vector and magnetic
  /// field (device coordinates, Android/sensors_plus convention). Mirrors
  /// Android's `SensorManager.getRotationMatrix` + `getOrientation` azimuth.
  /// Returns radians 0..2π, or null in free fall / when vectors are parallel.
  static double? tiltCompensatedHeading({
    required double gx,
    required double gy,
    required double gz,
    required double mx,
    required double my,
    required double mz,
  }) {
    // East = M × G
    var hx = my * gz - mz * gy;
    var hy = mz * gx - mx * gz;
    var hz = mx * gy - my * gx;
    final normH = math.sqrt(hx * hx + hy * hy + hz * hz);
    final normG = math.sqrt(gx * gx + gy * gy + gz * gz);
    if (normH < 0.1 || normG < 0.1) return null;
    hx /= normH;
    hy /= normH;
    hz /= normH;
    final ax = gx / normG, az = gz / normG;
    // North = G × East (only its y component is needed)
    final northY = az * hx - ax * hz;
    return _wrap(math.atan2(hy, northY));
  }

  void _emit(HeadingSource source) {
    final rad = _fused;
    if (rad == null || _controller.isClosed) return;
    final deg = rad * 180 / math.pi;
    final now = _clock();
    final last = _lastEmitted;
    if (last != null) {
      final delta = _shortestDelta(last.degrees * math.pi / 180, rad).abs() *
          180 /
          math.pi;
      final tooSoon =
          _lastEmitAt != null && now.difference(_lastEmitAt!) < minEmitInterval;
      if (delta < emitThresholdDeg || tooSoon) return;
    }
    final reading = HeadingReading(
      degrees: deg,
      source: source,
      needsCalibration: source != HeadingSource.gps && _needsCalibration,
    );
    _lastEmitted = reading;
    _lastEmitAt = now;
    _controller.add(reading);
  }

  static double _wrap(double rad) {
    final r = rad % (2 * math.pi);
    return r < 0 ? r + 2 * math.pi : r;
  }

  static double _shortestDelta(double from, double to) {
    var d = (to - from) % (2 * math.pi);
    if (d > math.pi) d -= 2 * math.pi;
    if (d < -math.pi) d += 2 * math.pi;
    return d;
  }
}
