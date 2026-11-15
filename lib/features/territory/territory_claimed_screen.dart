import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/core/widgets/osm_turf_map.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/models/territory_claimed_response.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/features/run/run_models.dart';

class TerritoryClaimedScreen extends StatelessWidget {
  const TerritoryClaimedScreen({super.key, required this.result});

  final ClaimResult result;

  void _goHome(BuildContext context) {
    Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
  }

  Future<void> _share(BuildContext context) async {
    final c = result.claimed;
    final text = c.shareText.isNotEmpty
        ? c.shareText
        : 'I just claimed ${c.territoryName} (${RunFormat.area(c.areaKm2)}) on BASER! #RunToClaim';
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      showAppSnackBar(context, 'Share text copied to clipboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = result.claimed;
    final polygon = result.polygon;
    final outcome = ClaimOutcome.fromStatus(data.status);
    final badges = {
      ...data.badgesEarned,
      if (data.badgeEarned != null && data.badgeEarned!.isNotEmpty)
        data.badgeEarned!,
    }.toList();
    final color =
        AppTheme.fromHex(SessionService.instance.user?.territoryColor);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome(context);
      },
      child: Scaffold(
        backgroundColor: AppTheme.darkBackground,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: outcome.color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: outcome.color.withValues(alpha: 0.3),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: Icon(outcome.icon, color: outcome.color, size: 40),
                ),
                const SizedBox(height: 16),
                Text(
                  outcome.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  data.message.isNotEmpty
                      ? data.message
                      : outcome.fallbackMessage(data),
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(color: Color(0xFF98A2B3), fontSize: 14),
                ),
                if (data.defenseLevel != null &&
                    outcome != ClaimOutcome.challengeFailed) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Defense level ${data.defenseLevel}',
                    style: const TextStyle(
                      color: AppTheme.neonLime,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final badge in badges)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.gold.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: AppTheme.gold.withValues(alpha: 0.6)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.military_tech,
                                  color: AppTheme.gold, size: 16),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Badge earned: $badge',
                                  style: const TextStyle(
                                    color: AppTheme.gold,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.darkSurface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: color.withValues(alpha: 0.4), width: 1.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: polygon.length >= 3
                        ? OsmTurfMap(
                            highlightPolygon: polygon,
                            highlightColor: color,
                            initialCenter: Geo.centroid(polygon)!,
                            showUserRadar: false,
                            isInteractive: false,
                            autoFitBounds: true,
                          )
                        : const EmptyStateView(
                            icon: Icons.map_outlined,
                            message: 'Map preview unavailable.',
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.darkSurface,
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.shield, color: color, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data.territoryName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${RunFormat.area(data.areaKm2)} • ${RunFormat.km(data.perimeterKm)} km perimeter'
                              '${data.ownerUsername.isNotEmpty ? ' • @${data.ownerUsername}' : ''}',
                              style: const TextStyle(
                                  color: Color(0xFF98A2B3), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Share',
                        onPressed: () => _share(context),
                        icon: Icon(Icons.share_outlined, color: color),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: data.territoryId > 0
                        ? () {
                            // Rebuild the shell so the map includes the new
                            // territory, then show its details on top.
                            final nav = Navigator.of(context);
                            nav.pushNamedAndRemoveUntil('/home', (_) => false);
                            nav.pushNamed(
                              '/territory-detail',
                              arguments: {'territoryId': data.territoryId},
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.lime,
                      foregroundColor: AppTheme.navy,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text(
                      'View Territory',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => _goHome(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF344054)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text(
                      'Return to Map',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Result of `claim-from-run`, which may mint, fortify, capture or fail.
enum ClaimOutcome {
  claimed('Territory Claimed!', Icons.emoji_events, AppTheme.gold),
  fortified('Base Fortified!', Icons.shield, AppTheme.neonLime),
  takeover('Hostile Takeover!', Icons.local_fire_department, AppTheme.danger),
  challengeFailed('Challenge Failed', Icons.flag_outlined, AppTheme.darkMuted);

  const ClaimOutcome(this.title, this.icon, this.color);
  final String title;
  final IconData icon;
  final Color color;

  static ClaimOutcome fromStatus(String status) => switch (status) {
        'fortified' => ClaimOutcome.fortified,
        'takeover' => ClaimOutcome.takeover,
        'challenge_failed' => ClaimOutcome.challengeFailed,
        _ => ClaimOutcome.claimed,
      };

  String fallbackMessage(TerritoryClaimedResponse c) => switch (this) {
        ClaimOutcome.claimed => 'You now hold ${c.territoryName}.',
        ClaimOutcome.fortified =>
          '${c.territoryName} is stronger against rivals.',
        ClaimOutcome.takeover => '${c.territoryName} is yours now.',
        ClaimOutcome.challengeFailed =>
          '${c.territoryName} stays with its owner. Run it faster to take it.',
      };
}
