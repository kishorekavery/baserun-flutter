import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/core/widgets/osm_turf_map.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/finish_run_request.dart';
import 'package:run_to_claim/data/models/gps_point.dart';
import 'package:run_to_claim/data/models/run_summary_response.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/heading_service.dart';
import 'package:run_to_claim/data/services/pedometer_service.dart';
import 'package:run_to_claim/data/services/route_proximity_service.dart';
import 'package:run_to_claim/data/services/runs_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/features/run/run_models.dart';
import 'package:run_to_claim/features/run/run_tracker.dart';

class RunInProgressScreen extends StatefulWidget {
  const RunInProgressScreen({
    super.key,
    required this.args,
    this.runsService,
    this.locationService,
    this.proximityService,
    this.pedometerService,
    this.headingService,
  });

  final RunStartArgs args;
  final RunsService? runsService;
  final DeviceLocationService? locationService;
  final RouteProximityService? proximityService;
  final PedometerService? pedometerService;
  final HeadingService? headingService;

  @override
  State<RunInProgressScreen> createState() => _RunInProgressScreenState();
}

class _RunInProgressScreenState extends State<RunInProgressScreen>
    with WidgetsBindingObserver {
  late final RunsService _runs;
  late final DeviceLocationService _location;
  late final RouteProximityService _proximity;
  late final PedometerService _pedometer;
  late final RunTracker _tracker;

  StreamSubscription<Position>? _positionSub;
  StreamSubscription<bool>? _proximitySub;
  StreamSubscription<int>? _stepsSub;
  Timer? _timer;

  bool _isLocked = false;
  bool _isPocketMode = false;
  bool _finishing = false;
  bool _togglingPause = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _runs = widget.runsService ?? RunsService();
    _location = widget.locationService ?? DeviceLocationService();
    _proximity = widget.proximityService ?? RouteProximityService();
    _pedometer = widget.pedometerService ?? PedometerService();

    SessionService.instance.runInProgress = true;
    _tracker = RunTracker(
      activityId: widget.args.activityId,
      runs: _runs,
    )..addListener(_onTrackerChanged);

    _pedometer
      ..reset()
      ..start();
    _stepsSub = _pedometer.stepStream.listen(_tracker.setHardwareSteps);

    _proximity.startProximityMonitoring();
    _proximitySub = _proximity.proximityStateStream.listen((isNear) {
      if (!mounted) return;
      setState(() {
        _isPocketMode = isNear;
        if (isNear) _isLocked = true;
      });
    });

    _positionSub = _location.positionStream.listen(_onPosition);
    _location.startTracking();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _tracker.tick();
      if (_tracker.activeSeconds % 10 == 0) {
        unawaited(_tracker.flushTelemetry());
      }
    });
  }

  void _onTrackerChanged() {
    if (mounted) setState(() {});
  }

  void _onPosition(Position pos) {
    _tracker.addFix(
      GpsPoint(
        latitude: pos.latitude,
        longitude: pos.longitude,
        timestamp: pos.timestamp,
        altitude: pos.altitude,
        speed: pos.speed,
        accuracy: pos.accuracy,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed ||
        state == AppLifecycleState.paused) {
      unawaited(_tracker.flushTelemetry());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SessionService.instance.runInProgress = false;
    _timer?.cancel();
    _positionSub?.cancel();
    _proximitySub?.cancel();
    _stepsSub?.cancel();
    widget.pedometerService == null ? _pedometer.dispose() : _pedometer.stop();
    _proximity.stopProximityMonitoring();
    _location.stopTracking();
    _tracker
      ..removeListener(_onTrackerChanged)
      ..dispose();
    super.dispose();
  }

  Future<void> _togglePause() async {
    if (_togglingPause) return;
    HapticFeedback.mediumImpact();
    final pausing = !_tracker.isPaused;
    pausing ? _tracker.pause() : _tracker.resume();
    setState(() => _togglingPause = true);
    try {
      if (pausing) {
        await _runs.pauseRun(widget.args.activityId);
        unawaited(_tracker.flushTelemetry());
      } else {
        await _runs.resumeRun(widget.args.activityId);
      }
    } catch (e) {
      // The local timer is authoritative; the server catches up on finish.
      if (mounted) {
        showAppSnackBar(
          context,
          'Couldn\'t sync ${pausing ? 'pause' : 'resume'}: ${friendlyError(e)}',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _togglingPause = false);
    }
  }

  Future<void> _finishRun() async {
    if (_finishing) return;
    final autoPaused = !_tracker.isPaused;
    if (autoPaused) _tracker.pause();
    setState(() => _finishing = true);

    RunSummaryResponse? summary;
    Object? error;
    try {
      await _tracker.flushTelemetry(force: true);
      summary = await _runs.finishRun(
        widget.args.activityId,
        FinishRunRequest(
          steps: _tracker.steps,
          calories: _tracker.calories,
          elevationGainM:
              double.parse(_tracker.elevationGainM.toStringAsFixed(1)),
          distanceKm: double.parse(_tracker.distanceKm.toStringAsFixed(3)),
          activeSeconds: _tracker.activeSeconds,
          endLatitude: _tracker.currentLocation?.latitude,
          endLongitude: _tracker.currentLocation?.longitude,
          points: _tracker.points,
        ),
      );
    } catch (e) {
      error = e;
      // A slow backend may have finished the run even though our request
      // timed out; a repeat /finish would then fail, so check the summary.
      summary = await _completedSummaryOrNull();
    }
    if (!mounted) return;

    if (summary == null) {
      if (autoPaused) _tracker.resume();
      setState(() => _finishing = false);
      final expired = error is ApiException && error.isUnauthorized;
      showAppSnackBar(
        context,
        expired
            ? 'Your session expired, so this run can\'t be saved. Log in again to keep tracking.'
            : 'Couldn\'t save your run. ${friendlyError(error!)}',
        isError: true,
        duration: const Duration(seconds: 5),
      );
      return;
    }

    unawaited(SessionService.instance.refreshQuietly());
    Navigator.pushReplacementNamed(
      context,
      '/run-summary',
      arguments: CompletedRun(
        summary: summary,
        // Snapshot: the tracker is disposed with this screen.
        points: List.of(_tracker.points),
        isClosedLoop: _tracker.isLoopClosed,
        localDistanceKm: _tracker.distanceKm,
        activeSeconds: _tracker.activeSeconds,
        startLocation: _tracker.startLocation,
      ),
    );
  }

  Future<RunSummaryResponse?> _completedSummaryOrNull() async {
    try {
      final s = await _runs.getRunSummary(widget.args.activityId);
      final status = s.status.toLowerCase();
      return status == 'completed' || status == 'finished' ? s : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _confirmExit() async {
    if (_finishing) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'End this run?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${RunFormat.km(_tracker.distanceKm)} km in ${RunFormat.duration(_tracker.activeSeconds)}',
                style: const TextStyle(color: AppTheme.darkMuted, fontSize: 13),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, 'finish'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.lime,
                  foregroundColor: AppTheme.navy,
                ),
                child: const Text('Finish & save'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'discard'),
                style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                child: const Text('Discard run'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                style: TextButton.styleFrom(foregroundColor: Colors.white70),
                child: const Text('Keep running'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'finish') {
      await _finishRun();
    } else if (choice == 'discard') {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _tracker;
    final current = t.currentLocation;
    final path = t.path;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: AppTheme.darkBackground,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: OsmTurfMap(
                userLocation: current,
                initialCenter: current ??
                    widget.args.startLocation ??
                    const LatLng(13.0827, 80.2707),
                initialZoom: 17,
                routePoints: widget.args.routePoints,
                liveRunTrace: path,
                baseOrigin: t.startLocation,
                baseTerritoryPolygon: t.isLoopClosed ? path : null,
                isLoopClosed: t.isLoopClosed,
                showUserRadar: current != null,
                showHeading: true,
                headingService: widget.headingService,
                followUser: true,
                controlsTop: 120,
              ),
            ),
            _buildTopBar(),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: SafeArea(top: false, child: _buildHud()),
            ),
            if (_finishing)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.55),
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: AppTheme.lime),
                        SizedBox(height: 14),
                        Text(
                          'Saving your run…',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.darkBackground.withValues(alpha: 0.9),
              AppTheme.darkBackground.withValues(alpha: 0),
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 14, 16),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'End run',
                  onPressed: _isLocked ? null : _confirmExit,
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        _tracker.isPaused ? 'Paused' : 'Running',
                        style: TextStyle(
                          color:
                              _tracker.isPaused ? AppTheme.gold : Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        widget.args.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.neonCyan,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (widget.args.targetPace != null)
                        Text(
                          'Beat ${widget.args.targetPace} /km to take it',
                          key: const Key('run_target_pace'),
                          style: const TextStyle(
                            color: AppTheme.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                if (_isPocketMode)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.lime.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.lime),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sensors, color: AppTheme.lime, size: 12),
                        SizedBox(width: 4),
                        Text(
                          'POCKET',
                          style: TextStyle(
                            color: AppTheme.lime,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                _GpsIndicator(signal: _tracker.signal),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHud() {
    final t = _tracker;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildBaseCircuitBadge(),
          Row(
            children: [
              Expanded(
                child: _StatColumn(
                  label: 'Distance',
                  value: RunFormat.km(t.distanceKm),
                  unit: 'km',
                ),
              ),
              Expanded(
                child: _StatColumn(
                  label: 'Duration',
                  value: RunFormat.duration(t.activeSeconds),
                ),
              ),
              Expanded(
                child: _StatColumn(
                  label: 'Pace',
                  value: RunFormat.pace(t.activeSeconds, t.distanceKm),
                  unit: '/km',
                ),
              ),
              Expanded(
                child: _StatColumn(
                  label: t.hasHardwareSteps ? 'Steps' : 'Steps (est.)',
                  value: t.steps.toString(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Stack(
            children: [
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            key: const Key('run_pause_button'),
                            onPressed:
                                _isLocked || _finishing ? null : _togglePause,
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  t.isPaused ? AppTheme.lime : AppTheme.danger,
                              foregroundColor:
                                  t.isPaused ? AppTheme.navy : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            child: Text(
                              t.isPaused ? 'Resume' : 'Pause',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        key: const Key('run_lock_button'),
                        tooltip: _isLocked ? 'Hold to unlock' : 'Lock controls',
                        onPressed: _isLocked
                            ? null
                            : () => setState(() => _isLocked = true),
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.darkSurfaceAlt,
                          foregroundColor: const Color(0xFF98A2B3),
                          padding: const EdgeInsets.all(14),
                        ),
                        icon: const Icon(Icons.lock_open_outlined),
                      ),
                    ],
                  ),
                  if (t.isPaused) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        key: const Key('run_finish_button'),
                        onPressed: _isLocked || _finishing ? null : _finishRun,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF344054)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Finish Run & Review Summary',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (_isLocked)
                Positioned.fill(
                  child: GestureDetector(
                    key: const Key('run_unlock_overlay'),
                    behavior: HitTestBehavior.opaque,
                    onLongPress: () {
                      HapticFeedback.heavyImpact();
                      setState(() => _isLocked = false);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.darkSurface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock, color: AppTheme.lime, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'Controls locked — press and hold to unlock',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBaseCircuitBadge() {
    final t = _tracker;
    final Color color;
    final IconData icon;
    final String title;
    final String subtitle;

    if (t.isLoopClosed) {
      color = AppTheme.neonLime;
      icon = Icons.verified;
      title = 'Base Circuit Closed!';
      subtitle =
          '~${RunFormat.area(t.areaKm2)} ready to claim — finish to submit';
    } else if (t.hasLeftBase) {
      color = AppTheme.neonCyan;
      icon = Icons.loop;
      title = 'Return to your base to close the loop';
      subtitle =
          '${t.distanceToStartM.round()} m from base • ${RunFormat.km(t.distanceKm)} km covered';
    } else if (t.signal == GpsSignal.searching) {
      color = AppTheme.gold;
      icon = Icons.satellite_alt;
      title = 'Waiting for GPS…';
      subtitle = 'Stay in an open area for a stronger signal';
    } else {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.darkSurfaceAlt.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.8), width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFB8C2D1),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GpsIndicator extends StatelessWidget {
  const _GpsIndicator({required this.signal});

  final GpsSignal signal;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (signal) {
      GpsSignal.good => (AppTheme.neonLime, 'GPS'),
      GpsSignal.weak => (AppTheme.gold, 'WEAK'),
      GpsSignal.searching => (Colors.redAccent, 'NO GPS'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.darkSurfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.signal_cellular_alt, color: color, size: 16),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({required this.label, required this.value, this.unit});

  final String label;
  final String value;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppTheme.darkMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                if (unit != null)
                  TextSpan(
                    text: ' $unit',
                    style: const TextStyle(
                      color: AppTheme.darkMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
