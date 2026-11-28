import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/gps_point.dart';
import 'package:run_to_claim/data/services/runs_service.dart';

enum GpsSignal { searching, weak, good }

/// Turns raw GPS fixes into run metrics and streams them to the backend.
///
/// Fixes are rejected when they are inaccurate, too close to the previous
/// point (jitter) or imply an impossible speed (multipath jumps). Distance is
/// not accumulated across a pause.
class RunTracker extends ChangeNotifier {
  RunTracker({
    required this.activityId,
    required RunsService runs,
    DateTime Function()? clock,
  })  : _runs = runs,
        _clock = clock ?? DateTime.now;

  final String activityId;
  final RunsService _runs;
  final DateTime Function() _clock;

  static const double maxAccuracyM = 30;
  static const double minStepM = 3;
  static const double maxSpeedMps = 12; // ~43 km/h, far above running pace
  // Mirrors the server's claim rule: >= 300 m covered and back within 50 m
  // of the first fix.
  static const double leaveBaseM = 75;
  static const double closeLoopM = 50;
  static const double minLoopKm = 0.3;
  static const int telemetryBatchSize = 20;
  static const int maxPendingPoints = 2000;
  static const double kcalPerKm = 65; // ~1 kcal/kg/km for a 65 kg runner
  static const double strideM = 0.75;
  static const Duration retryBackoff = Duration(seconds: 15);

  final List<GpsPoint> _points = [];
  final List<LatLng> _path = [];
  final List<GpsPoint> _pending = [];
  bool _flushing = false;
  DateTime? _retryAfter;

  LatLng? _start;
  GpsPoint? _anchor;
  bool _reanchor = false;
  double? _smoothedAltitude;
  double? _altitudeBase;

  double _distanceKm = 0;
  int _activeSeconds = 0;
  bool _paused = false;
  bool _hasLeftBase = false;
  bool _isLoopClosed = false;
  bool _serverLoopClosed = false;
  double _distanceToStartM = 0;
  double _elevationGainM = 0;
  double? _lastAccuracy;
  DateTime? _lastFixAt;
  int? _hardwareSteps;

  /// Read-only views (no copying); they grow as fixes are accepted.
  late final List<GpsPoint> points = UnmodifiableListView(_points);
  late final List<LatLng> path = UnmodifiableListView(_path);
  LatLng? get startLocation => _start;
  LatLng? get currentLocation => _path.isEmpty ? _start : _path.last;
  double get distanceKm => _distanceKm;
  int get activeSeconds => _activeSeconds;
  bool get isPaused => _paused;
  bool get hasLeftBase => _hasLeftBase;

  /// Closed by local detection, or confirmed by the server's telemetry.
  bool get isLoopClosed => _isLoopClosed || _serverLoopClosed;
  double get distanceToStartM => _distanceToStartM;
  double get elevationGainM => _elevationGainM;
  int get pendingTelemetry => _pending.length;
  int get calories => (_distanceKm * kcalPerKm).round();
  int get steps => _hardwareSteps ?? (_distanceKm * 1000 / strideM).round();
  bool get hasHardwareSteps => _hardwareSteps != null;
  double get areaKm2 {
    if (!isLoopClosed) return 0;
    if (_areaForLength != _path.length) {
      _areaForLength = _path.length;
      _area = Geo.polygonAreaKm2(_path);
    }
    return _area;
  }

  int _areaForLength = -1;
  double _area = 0;

  GpsSignal get signal {
    final at = _lastFixAt;
    if (at == null || _clock().difference(at).inSeconds > 15) {
      return GpsSignal.searching;
    }
    final acc = _lastAccuracy ?? maxAccuracyM;
    return acc <= 15 ? GpsSignal.good : GpsSignal.weak;
  }

  /// Feeds one raw GPS fix. Returns true when it was accepted into the path.
  bool addFix(GpsPoint fix) {
    _lastAccuracy = fix.accuracy;
    _lastFixAt = _clock();

    if (_paused) {
      notifyListeners();
      return false;
    }
    if ((fix.accuracy ?? 0) > maxAccuracyM) {
      notifyListeners();
      return false;
    }

    final here = LatLng(fix.latitude, fix.longitude);
    final anchor = _anchor;

    if (anchor == null || _reanchor) {
      // The base is the first accurate live fix, never a cached position.
      _start ??= here;
      _accept(fix, addDistanceM: 0);
      _reanchor = false;
      return true;
    }

    final stepM = Geo.metersBetween(
      LatLng(anchor.latitude, anchor.longitude),
      here,
    );
    if (stepM < minStepM) {
      notifyListeners();
      return false;
    }
    final dt =
        fix.timestamp.difference(anchor.timestamp).inMilliseconds / 1000.0;
    if (dt > 0 && stepM / dt > maxSpeedMps) {
      notifyListeners();
      return false;
    }

    _accept(fix, addDistanceM: stepM);
    return true;
  }

  void _accept(GpsPoint fix, {required double addDistanceM}) {
    _points.add(fix);
    _path.add(LatLng(fix.latitude, fix.longitude));
    _pending.add(fix);
    _anchor = fix;
    _distanceKm += addDistanceM / 1000.0;
    _trackElevation(fix.altitude);

    final start = _start!;
    _distanceToStartM =
        Geo.metersBetween(start, LatLng(fix.latitude, fix.longitude));
    if (_distanceToStartM >= leaveBaseM) _hasLeftBase = true;
    if (_hasLeftBase &&
        _distanceToStartM <= closeLoopM &&
        _distanceKm >= minLoopKm) {
      _isLoopClosed = true;
    }

    if (_pending.length >= telemetryBatchSize) unawaited(flushTelemetry());
    notifyListeners();
  }

  void _trackElevation(double? altitude) {
    if (altitude == null || altitude == 0) return;
    _smoothedAltitude = _smoothedAltitude == null
        ? altitude
        : _smoothedAltitude! * 0.8 + altitude * 0.2;
    _altitudeBase ??= _smoothedAltitude;
    final diff = _smoothedAltitude! - _altitudeBase!;
    // Hysteresis: only count sustained climbs, ignore GPS altitude noise.
    if (diff >= 2) {
      _elevationGainM += diff;
      _altitudeBase = _smoothedAltitude;
    } else if (diff <= -2) {
      _altitudeBase = _smoothedAltitude;
    }
  }

  /// Advances the run clock by one second (call from a 1 Hz timer).
  void tick() {
    if (_paused) return;
    _activeSeconds++;
    notifyListeners();
  }

  void setHardwareSteps(int steps) {
    _hardwareSteps = steps;
    notifyListeners();
  }

  void pause() {
    _paused = true;
    notifyListeners();
  }

  void resume() {
    _paused = false;
    // Don't count the distance covered while paused.
    _reanchor = true;
    notifyListeners();
  }

  /// Sends buffered points to `POST /runs/{id}/telemetry`. Points stay
  /// buffered on failure and are retried after [retryBackoff] (or right away
  /// with [force], e.g. before finishing).
  Future<void> flushTelemetry({bool force = false}) async {
    if (_flushing || _pending.isEmpty) return;
    if (!force && _retryAfter != null && _clock().isBefore(_retryAfter!)) {
      return;
    }
    _flushing = true;
    final batch = List<GpsPoint>.from(_pending);
    try {
      // No user_id: the backend takes it as a UUID and identifies the runner
      // from the bearer token anyway.
      final res = await _runs.postTelemetry(
        activityId: activityId,
        points: batch,
        steps: steps,
        activeSeconds: _activeSeconds,
      );
      _pending.removeRange(0, batch.length.clamp(0, _pending.length));
      _retryAfter = null;
      if (res.isLoopClosed == true && !_serverLoopClosed) {
        _serverLoopClosed = true;
        notifyListeners();
      }
    } on ApiException catch (e) {
      if (e.isConflict || e.isForbidden) {
        // Run already completed / not ours: retrying can never succeed.
        debugPrint('RunTracker: dropping telemetry, server refused: $e');
        _pending.clear();
        return;
      }
      _onFlushFailed(e);
    } catch (e) {
      _onFlushFailed(e);
    } finally {
      _flushing = false;
    }
  }

  void _onFlushFailed(Object e) {
    debugPrint('RunTracker: telemetry flush failed, will retry: $e');
    _retryAfter = _clock().add(retryBackoff);
    if (_pending.length > maxPendingPoints) {
      _pending.removeRange(0, _pending.length - maxPendingPoints);
    }
  }
}
