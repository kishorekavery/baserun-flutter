import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/core/widgets/osm_turf_map.dart';
import 'package:run_to_claim/core/widgets/runner_avatar.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/territory_detail_response.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/data/services/route_proximity_service.dart';
import 'package:run_to_claim/data/services/territories_service.dart';
import 'package:run_to_claim/features/run/run_launcher.dart';

class TerritoryDetailsScreen extends StatefulWidget {
  const TerritoryDetailsScreen({
    super.key,
    required this.territoryId,
    this.territoriesService,
    this.runLauncher,
  });

  final int territoryId;
  final TerritoriesService? territoriesService;
  final RunLauncher? runLauncher;

  @override
  State<TerritoryDetailsScreen> createState() => _TerritoryDetailsScreenState();
}

class _TerritoryDetailsScreenState extends State<TerritoryDetailsScreen> {
  late final TerritoriesService _service;
  TerritoryDetailResponse? _detail;
  String? _error;
  bool _challenging = false;
  bool _launching = false;

  @override
  void initState() {
    super.initState();
    _service = widget.territoriesService ?? TerritoriesService();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() => _error = null);
    try {
      final res = await _service.getTerritoryDetails(
        widget.territoryId,
        currentUserId: SessionService.instance.userId,
      );
      if (mounted) setState(() => _detail = res);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException && e.isNotFound
            ? 'This territory no longer exists.'
            : friendlyError(e);
      });
    }
  }

  Future<void> _onChallenge(TerritoryDetailResponse item) async {
    setState(() => _challenging = true);
    try {
      final res = await _service.challengeTerritory(item.id);
      if (!mounted) return;
      setState(() => _challenging = false);
      final start = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.darkSurface,
          title: const Text(
            'Challenge issued!',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          content: Text(
            res.instructions.isNotEmpty
                ? res.instructions
                : 'Run a loop around ${item.name} to take it from @${item.ownerUsername}.',
            style: const TextStyle(color: Color(0xFFB8C2D1), height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child:
                  const Text('Later', style: TextStyle(color: Colors.white70)),
            ),
            TextButton(
              key: const Key('start_challenge_run'),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Start run',
                  style: TextStyle(color: AppTheme.lime)),
            ),
          ],
        ),
      );
      if (start == true && mounted) {
        await _runOnTerritory(item,
            targetPace: res.targetPace ?? item.recordPace);
      }
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyError(e), isError: true);
    } finally {
      if (mounted) setState(() => _challenging = false);
    }
  }

  /// Fortify (own base) or challenge (rival base) by running its perimeter.
  Future<void> _runOnTerritory(
    TerritoryDetailResponse item, {
    String? targetPace,
  }) async {
    final ring = Geo.parseWkt(item.polygonWkt);
    final route = ring.length >= 3
        ? IdentifiedRoute(
            id: 'terr_${item.id}',
            territoryId: item.id,
            name: item.name,
            territoryName: item.name,
            latitude: ring.first.latitude,
            longitude: ring.first.longitude,
            distanceKm: 0,
            targetDistanceKm: item.perimeterKm,
            colorHex: item.ownerColor,
            pathPoints: ring,
          )
        : null;
    setState(() => _launching = true);
    try {
      final started = await (widget.runLauncher ?? RunLauncher()).launch(
        context,
        route: route,
        targetTerritoryId: item.id,
        title: item.isOwner ? 'Fortify ${item.name}' : 'Challenge ${item.name}',
        targetPace: item.isOwner ? null : targetPace,
      );
      if (started && mounted) await _loadDetail();
    } finally {
      if (mounted) setState(() => _launching = false);
    }
  }

  /// Newer backends say so explicitly; older ones only report ownership.
  bool _canChallenge(TerritoryDetailResponse item) =>
      item.canChallenge ??
      (SessionService.instance.isSignedIn && !item.isOwner);

  Future<void> _share(TerritoryDetailResponse item) async {
    await Clipboard.setData(ClipboardData(
      text: '${item.name} (${RunFormat.area(item.areaKm2)}) is held by '
          '@${item.ownerUsername} on BASER. Think you can take it? #RunToClaim',
    ));
    if (mounted) showAppSnackBar(context, 'Share text copied to clipboard');
  }

  @override
  Widget build(BuildContext context) {
    final item = _detail;

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBackground,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          item?.name ?? 'Territory',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (item != null)
            IconButton(
              tooltip: 'Share',
              onPressed: () => _share(item),
              icon: const Icon(Icons.share_outlined, color: Colors.white),
            ),
        ],
      ),
      body: SafeArea(
        child: _error != null
            ? ErrorStateView(message: _error!, onRetry: _loadDetail)
            : item == null
                ? const Center(
                    child: CircularProgressIndicator(color: AppTheme.lime))
                : RefreshIndicator(
                    onRefresh: _loadDetail,
                    child: _buildContent(item),
                  ),
      ),
    );
  }

  Widget _buildContent(TerritoryDetailResponse item) {
    final polygon = Geo.parseWkt(item.polygonWkt);
    final ownerColor = AppTheme.fromHex(item.ownerColor);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Container(
          height: 240,
          decoration: BoxDecoration(
            color: AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: ownerColor.withValues(alpha: 0.35)),
          ),
          clipBehavior: Clip.antiAlias,
          child: polygon.length >= 3
              ? OsmTurfMap(
                  highlightPolygon: polygon,
                  highlightColor: ownerColor,
                  initialCenter: Geo.centroid(polygon)!,
                  showUserRadar: false,
                  autoFitBounds: true,
                  showControls: false,
                )
              : const EmptyStateView(
                  icon: Icons.map_outlined,
                  message: 'No boundary recorded for this territory.',
                ),
        ),
        const SizedBox(height: 20),
        Text(
          item.name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          [
            RunFormat.area(item.areaKm2),
            if (item.perimeterKm > 0)
              '${RunFormat.km(item.perimeterKm)} km perimeter',
            if (item.claimedOn.isNotEmpty) 'Claimed ${item.claimedOn}',
          ].join(' • '),
          style: const TextStyle(color: AppTheme.darkMuted, fontSize: 13),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              RunnerAvatar(
                url: item.ownerAvatar,
                name: item.ownerUsername,
                color: ownerColor,
                ring: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '@${item.ownerUsername}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      item.clubName != null && item.clubName!.isNotEmpty
                          ? 'Holder • ${item.clubName}'
                          : 'Territory holder',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppTheme.darkMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: (item.isOwner ? AppTheme.neonLime : AppTheme.danger)
                      .withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  item.isOwner ? 'YOU OWN THIS' : 'RIVAL ZONE',
                  style: TextStyle(
                    color: item.isOwner ? AppTheme.neonLime : AppTheme.danger,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              Expanded(
                  child: _StatUnit(
                      value: '${item.totalRuns}', label: 'Total Runs')),
              Container(width: 1, height: 36, color: Colors.white12),
              Expanded(
                  child: _StatUnit(
                      value: RunFormat.km(item.totalKm), label: 'Total KM')),
              Container(width: 1, height: 36, color: Colors.white12),
              Expanded(
                  child: _StatUnit(
                      value: '${item.daysActive}', label: 'Days Held')),
            ],
          ),
        ),
        if (item.defenseLevel != null || item.recordPace != null) ...[
          const SizedBox(height: 12),
          Container(
            key: const Key('territory_battle_stats'),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.darkSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _StatUnit(
                    value: item.defenseLevel?.toString() ?? '–',
                    label: 'Defense',
                  ),
                ),
                Container(width: 1, height: 36, color: Colors.white12),
                Expanded(
                  child: _StatUnit(
                      value: item.recordPace ?? '–', label: 'Record Pace'),
                ),
                Container(width: 1, height: 36, color: Colors.white12),
                Expanded(
                  child: _StatUnit(
                    value:
                        '${item.timesDefended ?? 0}/${item.timesChallenged ?? 0}',
                    label: 'Held/Challenged',
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 28),
        if (item.isOwner)
          _ActionButton(
            key: const Key('fortify_button'),
            label: 'Fortify Base',
            icon: Icons.shield,
            color: AppTheme.neonLime,
            foreground: AppTheme.navy,
            busy: _launching,
            onPressed: _launching ? null : () => _runOnTerritory(item),
            caption: 'Run its perimeter again to raise its defense level.',
          )
        else if (_canChallenge(item))
          _ActionButton(
            key: const Key('challenge_button'),
            label: 'Challenge Base',
            icon: Icons.flag_outlined,
            color: AppTheme.danger,
            foreground: Colors.white,
            busy: _challenging || _launching,
            onPressed:
                _challenging || _launching ? null : () => _onChallenge(item),
            caption: item.recordPace != null
                ? 'Run the perimeter faster than ${item.recordPace} /km to take it.'
                : 'Run the perimeter to take it from @${item.ownerUsername}.',
          ),
      ],
    );
  }
}

class _StatUnit extends StatelessWidget {
  const _StatUnit({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.darkMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.foreground,
    required this.busy,
    required this.onPressed,
    required this.caption,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color foreground;
  final bool busy;
  final VoidCallback? onPressed;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 54,
          child: ElevatedButton.icon(
            onPressed: onPressed,
            icon: busy
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: foreground),
                  )
                : Icon(icon),
            label: Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: foreground,
              disabledBackgroundColor: color.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          caption,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.darkMuted, fontSize: 12),
        ),
      ],
    );
  }
}
