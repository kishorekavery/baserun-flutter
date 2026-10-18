import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/app_models.dart';
import '../widgets/osm_turf_map.dart';

class TerritoryClaimedScreen extends StatelessWidget {
  const TerritoryClaimedScreen({super.key, this.claimed});

  final TerritoryClaimedModel? claimed;

  @override
  Widget build(BuildContext context) {
    final data = claimed ??
        const TerritoryClaimedModel(
          status: 'claimed',
          message: 'You have successfully claimed Marina Beach (North)',
          territoryId: 1,
          territoryName: 'Marina Beach (North)',
          areaKm2: 2.4,
          perimeterKm: 6.2,
          ownerUsername: 'adventurer99',
          ownerAvatar: '',
          shareText: 'I just claimed Marina Beach (North) on Run to Claim!',
        );

    return Scaffold(
      backgroundColor: const Color(0xFF0C131F),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              const SizedBox(height: 12),

              // Glowing Gold Crown Celebration Icon
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFD700).withValues(alpha: 0.3),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.emoji_events,
                  color: Color(0xFFFFD700),
                  size: 40,
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                'Territory Claimed!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                data.message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF98A2B3),
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 20),

              // Glowing Territory Polygon Map Preview
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: OsmTurfMap(
                          showRoute: false,
                          highlightTerritoryId: data.territoryId,
                          showUserRadar: false,
                          userColor: const Color(0xFF00E5FF),
                          isInteractive: false,
                        ),
                      ),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF101828).withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFF00E5FF),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.workspace_premium,
                                  color: Color(0xFFFFD700), size: 24),
                              const SizedBox(height: 4),
                              Text(
                                data.territoryName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Claim Info Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF101828),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E5FF).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.shield,
                          color: Color(0xFF00E5FF), size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data.territoryName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${data.areaKm2} km² • Claimed by @${data.ownerUsername}',
                            style: const TextStyle(
                              color: Color(0xFF98A2B3),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(data.shareText),
                            backgroundColor: const Color(0xFF16253B),
                          ),
                        );
                      },
                      icon: const Icon(Icons.share_outlined,
                          color: Color(0xFF00E5FF)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Buttons: "View on Map" & "Share Achievement"
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacementNamed(
                      context,
                      '/territory-detail',
                      arguments: {'territoryId': data.territoryId},
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.lime,
                    foregroundColor: const Color(0xFF101828),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'View on Map',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.pushReplacementNamed(context, '/home'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF344054)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Return to Dashboard',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
