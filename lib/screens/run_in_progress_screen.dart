import 'dart:async';
import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../services/baserun_service.dart';
import '../widgets/osm_turf_map.dart';

class RunInProgressScreen extends StatefulWidget {
  const RunInProgressScreen({super.key, this.activityId});

  final String? activityId;

  @override
  State<RunInProgressScreen> createState() => _RunInProgressScreenState();
}

class _RunInProgressScreenState extends State<RunInProgressScreen> {
  final _service = BaseRunService();
  late String _activityId;

  Timer? _timer;
  int _seconds = 1938; // 32:18 initial or start from 0
  double _distance = 5.21;
  final String _pace = "6'11\"";
  bool _isPaused = false;
  bool _isLocked = false;
  double _routeProgress = 0.85;

  @override
  void initState() {
    super.initState();
    _activityId =
        widget.activityId ?? 'act_${DateTime.now().millisecondsSinceEpoch}';
    _startLiveTimer();
  }

  void _startLiveTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isPaused && mounted) {
        setState(() {
          _seconds++;
          _distance += 0.003;
          _routeProgress = (_routeProgress + 0.002).clamp(0.1, 1.0);
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _togglePause() {
    setState(() => _isPaused = !_isPaused);
  }

  Future<void> _finishRun() async {
    _timer?.cancel();
    final summary = await _service.finishRun(_activityId);
    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      '/run-summary',
      arguments: {'summary': summary},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C131F),
      body: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Live OpenStreetMap GPS Route Map
            Positioned.fill(
              child: OsmTurfMap(
                showRoute: true,
                routeProgress: _routeProgress,
                showUserRadar: true,
                userColor: const Color(0xFF00E5FF),
                isInteractive: true,
              ),
            ),

          // 2. Top Bar: < Running  GPS ||||
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () {
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        } else {
                          Navigator.pushReplacementNamed(context, '/home');
                        }
                      },
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const Text(
                      'Running',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16253B),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Text(
                            'GPS',
                            style: TextStyle(
                              color: Color(0xFF76FF03),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.signal_cellular_alt,
                              color: Color(0xFF76FF03), size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 3. Floating Quick Control Buttons on Right
          Positioned(
            right: 18,
            top: 130,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildFloatingButton(Icons.volume_up_outlined),
                const SizedBox(height: 10),
                _buildFloatingButton(Icons.layers_outlined),
              ],
            ),
          ),

          // 4. Live Running HUD & Controls at Bottom
          Positioned(
            left: 18,
            right: 18,
            bottom: 24,
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF101828),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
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
                  // 3-Metric Stats Row: Distance | Duration | Pace
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn(
                        label: 'Distance',
                        value: _distance.toStringAsFixed(2),
                        unit: 'km',
                      ),
                      _buildStatColumn(
                        label: 'Duration',
                        value: _formatDuration(_seconds),
                      ),
                      _buildStatColumn(
                        label: 'Pace',
                        value: _pace,
                        unit: '/km',
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Actions: Big Red Pause / Resume Button + Lock
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _togglePause,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isPaused
                                  ? AppTheme.lime
                                  : const Color(0xFFFF334B),
                              foregroundColor: _isPaused
                                  ? const Color(0xFF101828)
                                  : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            child: Text(
                              _isPaused ? 'Resume' : 'Pause',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      IconButton(
                        onPressed: () =>
                            setState(() => _isLocked = !_isLocked),
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFF16253B),
                          foregroundColor: _isLocked
                              ? AppTheme.lime
                              : const Color(0xFF98A2B3),
                          padding: const EdgeInsets.all(14),
                        ),
                        icon: Icon(
                            _isLocked ? Icons.lock : Icons.lock_open_outlined),
                      ),
                    ],
                  ),

                  // Finish Run option when paused
                  if (_isPaused) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _finishRun,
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
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildStatColumn({
    required String label,
    required String value,
    String? unit,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF8B9BB4),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (unit != null) ...[
                const TextSpan(text: ' '),
                TextSpan(
                  text: unit,
                  style: const TextStyle(
                    color: Color(0xFF8B9BB4),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFloatingButton(IconData icon) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFF101828).withValues(alpha: 0.85),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }
}
