import 'package:flutter/material.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/core/widgets/osm_turf_map.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/claim_from_run_request.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/data/services/territories_service.dart';
import 'package:run_to_claim/features/run/run_models.dart';
import 'package:run_to_claim/features/run/run_tracker.dart';

class RunSummaryScreen extends StatefulWidget {
  const RunSummaryScreen({
    super.key,
    required this.run,
    this.territoriesService,
  });

  final CompletedRun run;
  final TerritoriesService? territoriesService;

  @override
  State<RunSummaryScreen> createState() => _RunSummaryScreenState();
}

class _RunSummaryScreenState extends State<RunSummaryScreen> {
  late final TerritoriesService _territories;
  late final TextEditingController _nameController;
  bool _claiming = false;
  String? _error;

  CompletedRun get _run => widget.run;

  @override
  void initState() {
    super.initState();
    _territories = widget.territoriesService ?? TerritoriesService();
    final title = _run.summary.title.trim();
    _nameController = TextEditingController(
      text: title.isNotEmpty ? title : 'My Base',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _goHome() {
    Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
  }

  Future<void> _submitClaim() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give your territory a name.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _claiming = true;
      _error = null;
    });

    final polygon = _run.territoryPolygon;
    try {
      final claimed = await _territories.claimTerritoryFromRun(
        ClaimFromRunRequest(
          activityId: _run.summary.activityId,
          territoryName: name,
          areaKm2: double.parse(_run.areaKm2.toStringAsFixed(4)),
          perimeterKm: double.parse(_run.distanceKm.toStringAsFixed(3)),
          points: _run.points,
        ),
      );
      if (!mounted) return;
      await SessionService.instance.refreshQuietly();
      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        '/territory-claimed',
        arguments: ClaimResult(claimed: claimed, fallbackPolygon: polygon),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _claiming = false;
        _error = friendlyError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _run.summary;
    final polygon = _run.territoryPolygon;
    final path = _run.path;
    final duration = _run.durationLabel;
    final pace = _run.paceLabel;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_claiming) _goHome();
      },
      child: Scaffold(
        backgroundColor: AppTheme.darkBackground,
        appBar: AppBar(
          backgroundColor: AppTheme.darkBackground,
          elevation: 0,
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: 'Done',
            onPressed: _claiming ? null : _goHome,
            icon: const Icon(Icons.close, color: Colors.white),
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
              if (s.dateFormatted.isNotEmpty)
                Text(
                  s.dateFormatted,
                  style:
                      const TextStyle(color: AppTheme.darkMuted, fontSize: 11),
                ),
            ],
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  height: 220,
                  decoration: BoxDecoration(
                    color: AppTheme.darkSurface,
                    borderRadius: BorderRadius.circular(22),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: path.length >= 2
                      ? OsmTurfMap(
                          liveRunTrace: path,
                          baseTerritoryPolygon:
                              polygon.length >= 3 ? polygon : null,
                          isLoopClosed: _run.loopClosed,
                          baseOrigin: _run.startLocation ?? path.first,
                          initialCenter: path.first,
                          showUserRadar: false,
                          isInteractive: false,
                          autoFitBounds: true,
                        )
                      : const EmptyStateView(
                          icon: Icons.route_outlined,
                          message: 'No GPS route was recorded for this run.',
                        ),
                ),
                const SizedBox(height: 20),
                _buildLoopBanner(),
                Text(
                  s.title.isNotEmpty ? s.title : 'Your run',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${RunFormat.km(_run.distanceKm)} km  |  $duration  |  $pace /km',
                  style: const TextStyle(
                    color: AppTheme.neonCyan,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'Steps',
                        value: s.steps.toString(),
                        icon: Icons.directions_walk,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _MetricCard(
                        label: 'Calories',
                        value: '${s.calories} kcal',
                        icon: Icons.local_fire_department,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'Avg. Speed',
                        value: '${s.avgSpeedKmh.toStringAsFixed(1)} km/h',
                        icon: Icons.speed,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _MetricCard(
                        label: 'Elevation',
                        value: '${s.elevationGainM.round()} m',
                        icon: Icons.terrain,
                      ),
                    ),
                  ],
                ),
                if (s.badgesEarned.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final badge in s.badgesEarned)
                        Chip(
                          avatar: const Icon(Icons.military_tech,
                              color: AppTheme.gold, size: 18),
                          label: Text('New badge: $badge'),
                          backgroundColor:
                              AppTheme.gold.withValues(alpha: 0.12),
                          labelStyle: const TextStyle(
                            color: AppTheme.gold,
                            fontWeight: FontWeight.w700,
                          ),
                          side: BorderSide(
                              color: AppTheme.gold.withValues(alpha: 0.5)),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                if (_run.canClaim) ..._buildClaimForm() else _buildDoneButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoopBanner() {
    final closed = _run.loopClosed;
    final alreadyClaimed = _run.summary.isClaimed;
    final color = closed ? AppTheme.neonCyan : AppTheme.gold;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              closed ? Icons.shield_outlined : Icons.info_outline,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  closed ? 'BASE TERRITORY FORMED' : 'LOOP NOT CLOSED',
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  alreadyClaimed
                      ? 'This run has already been submitted for a territory claim.'
                      : closed
                          ? 'You finished back at your base. Area: ${RunFormat.area(_run.areaKm2)}'
                          : 'Loop was not closed. Activity saved to your run history. '
                              'Next time, cover at least ${(RunTracker.minLoopKm * 1000).round()} m and '
                              'finish within ${RunTracker.closeLoopM.round()} m of your start to claim it.',
                  style: const TextStyle(
                    color: Color(0xFFB8C2D1),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildClaimForm() {
    return [
      const Text(
        'NAME YOUR TERRITORY',
        style: TextStyle(
          color: AppTheme.darkMuted,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _nameController,
        enabled: !_claiming,
        maxLength: 60,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: AppTheme.darkSurface,
          hintText: 'e.g. Marina Beach South Base',
          hintStyle: const TextStyle(color: AppTheme.darkMuted),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppTheme.neonCyan),
          ),
        ),
      ),
      if (_error != null) ...[
        const SizedBox(height: 12),
        InlineErrorBanner(message: _error!),
      ],
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          key: const Key('claim_territory_button'),
          onPressed: _claiming ? null : _submitClaim,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.lime,
            foregroundColor: AppTheme.navy,
            disabledBackgroundColor: AppTheme.lime.withValues(alpha: 0.5),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: _claiming
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppTheme.navy),
                )
              : const Text(
                  'Claim This Base',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
        ),
      ),
      const SizedBox(height: 8),
      Center(
        child: TextButton(
          onPressed: _claiming ? null : _goHome,
          child: const Text('Skip for now',
              style: TextStyle(color: AppTheme.darkMuted)),
        ),
      ),
    ];
  }

  Widget _buildDoneButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _goHome,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.lime,
          foregroundColor: AppTheme.navy,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: const Text(
          'Back to Map',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(
      {required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.darkMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(icon, color: AppTheme.darkMuted, size: 18),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
