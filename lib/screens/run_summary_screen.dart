import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/app_models.dart';
import '../services/baserun_service.dart';
import '../widgets/osm_turf_map.dart';

class RunSummaryScreen extends StatefulWidget {
  const RunSummaryScreen({super.key, this.summary});

  final RunSummaryModel? summary;

  @override
  State<RunSummaryScreen> createState() => _RunSummaryScreenState();
}

class _RunSummaryScreenState extends State<RunSummaryScreen> {
  final _service = BaseRunService();
  late RunSummaryModel _summary;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _summary = widget.summary ??
        const RunSummaryModel(
          activityId: 'act_demo_1',
          userId: '1',
          title: 'Marina Beach Loop',
          status: 'finished',
          dateFormatted: 'Nov 10, 2024 • 6:42 AM',
          distanceKm: 5.21,
          durationFormatted: '32:18',
          paceFormatted: "6'11\" /km",
          steps: 6982,
          calories: 412,
          avgSpeedKmh: 9.7,
          elevationGainM: 12.0,
          canClaimTerritory: true,
        );
  }

  Future<void> _submitClaim() async {
    setState(() => _loading = true);
    final claimResult = await _service.claimTerritory(
      activityId: _summary.activityId,
      territoryName: 'Marina Beach (North)',
    );
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.pushReplacementNamed(
      context,
      '/territory-claimed',
      arguments: {'claimed': claimResult},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C131F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0C131F),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pushReplacementNamed(context, '/home'),
          icon: const Icon(Icons.arrow_back, color: Colors.white),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Run Summary',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              _summary.dateFormatted,
              style: const TextStyle(
                color: Color(0xFF8B9BB4),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Map preview with completed loop
              Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: const OsmTurfMap(
                  showRoute: true,
                  routeProgress: 1.0,
                  showUserRadar: false,
                  userColor: Color(0xFF00E5FF),
                  isInteractive: false,
                ),
              ),

              const SizedBox(height: 20),

              // Title & Top 3 Metrics
              Text(
                _summary.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${_summary.distanceKm} km  |  ${_summary.durationFormatted}  |  ${_summary.paceFormatted}',
                style: const TextStyle(
                  color: Color(0xFF00E5FF),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 20),

              // 2x2 Metric Cards Grid
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      label: 'Steps',
                      value: _summary.steps.toString(),
                      icon: Icons.directions_walk,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildMetricCard(
                      label: 'Calories',
                      value: '${_summary.calories} kcal',
                      icon: Icons.local_fire_department,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      label: 'Avg. Speed',
                      value: '${_summary.avgSpeedKmh} km/h',
                      icon: Icons.speed,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildMetricCard(
                      label: 'Elevation',
                      value: '${_summary.elevationGainM.toInt()} m',
                      icon: Icons.terrain,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // Big neon lime button: "Submit for Territory Claim"
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submitClaim,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.lime,
                    foregroundColor: const Color(0xFF101828),
                    elevation: 6,
                    shadowColor: AppTheme.lime.withValues(alpha: 0.4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF101828),
                          ),
                        )
                      : const Text(
                          'Submit for Territory Claim',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF101828),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF8B9BB4),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(icon, color: const Color(0xFF8B9BB4), size: 18),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
