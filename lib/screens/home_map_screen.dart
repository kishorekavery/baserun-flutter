import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/app_models.dart';
import '../services/baserun_service.dart';
import '../widgets/osm_turf_map.dart';

class HomeMapScreen extends StatefulWidget {
  const HomeMapScreen({super.key, this.onStartRun});

  final VoidCallback? onStartRun;

  @override
  State<HomeMapScreen> createState() => _HomeMapScreenState();
}

class _HomeMapScreenState extends State<HomeMapScreen> {
  final _service = BaseRunService();
  HomeMapModel? _mapData;
  String _selectedTab = 'Map';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadHomeMap();
  }

  Future<void> _loadHomeMap() async {
    final data = await _service.getHomeMap();
    if (mounted) {
      setState(() => _mapData = data);
    }
  }

  Future<void> _startRun() async {
    if (widget.onStartRun != null) {
      widget.onStartRun!();
      return;
    }

    setState(() => _loading = true);
    final res = await _service.startRun(title: 'Marina Beach Loop');
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.pushNamed(
      context,
      '/run-in-progress',
      arguments: {'activityId': res.activityId},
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
          // 1. OpenStreetMap Tile Map + Turf Zones
          Positioned.fill(
            child: OsmTurfMap(
              territories: _mapData?.territories,
              showRoute: false,
              showUserRadar: true,
              userColor: const Color(0xFF00E5FF),
              isInteractive: true,
            ),
          ),

          // 2. Top Header & Segmented Filter
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Column(
                children: [
                  // App Title & Top Icons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Run to Claim',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () {},
                            icon: const Icon(Icons.notifications_none,
                                color: Colors.white),
                          ),
                          IconButton(
                            onPressed: () {},
                            icon: const Icon(Icons.settings_outlined,
                                color: Colors.white),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Pill Tabs: [Map] [Feed] [Challenges]
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16253B).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Row(
                      children: ['Map', 'Feed', 'Challenges'].map((tab) {
                        final active = _selectedTab == tab;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedTab = tab),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: active
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                tab,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: active
                                      ? const Color(0xFF101828)
                                      : const Color(0xFFB8C2D1),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Floating Map Recenter Button
          Positioned(
            right: 18,
            bottom: 180,
            child: FloatingActionButton.small(
              heroTag: null,
              backgroundColor: const Color(0xFF16253B),
              foregroundColor: AppTheme.cyan,
              onPressed: _loadHomeMap,
              child: const Icon(Icons.my_location, size: 20),
            ),
          ),

          // 4. Territory Legend & Ready to Run Bottom Card
          Positioned(
            left: 18,
            right: 18,
            bottom: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Legend
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF101828).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildLegendItem(
                          'Your Territory', const Color(0xFF00E5FF)),
                      _buildLegendItem(
                          'Club Territory', const Color(0xFFE91E63)),
                      _buildLegendItem('Unclaimed', const Color(0xFF76FF03)),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // "Ready to Run?" Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF101828),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ready to Run?',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Track your run and claim territories (${_mapData?.activeRunnersNearby ?? 42} runners active)',
                        style: const TextStyle(
                          color: Color(0xFF98A2B3),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _loading ? null : _startRun,
                          icon: _loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF101828),
                                  ),
                                )
                              : const Icon(Icons.play_arrow, size: 24),
                          label: Text(
                            _loading ? 'Starting...' : 'Start Run',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.lime,
                            foregroundColor: const Color(0xFF101828),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFCFD6E0),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
