import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/baserun_service.dart';
import '../widgets/osm_turf_map.dart';

class TerritoryDetailsScreen extends StatefulWidget {
  const TerritoryDetailsScreen({super.key, this.territoryId = 1});

  final int territoryId;

  @override
  State<TerritoryDetailsScreen> createState() => _TerritoryDetailsScreenState();
}

class _TerritoryDetailsScreenState extends State<TerritoryDetailsScreen> {
  final _service = BaseRunService();
  TerritoryDetailModel? _detail;
  bool _challenging = false;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final res = await _service.getTerritoryDetail(widget.territoryId);
    if (mounted) {
      setState(() => _detail = res);
    }
  }

  Future<void> _onChallenge() async {
    setState(() => _challenging = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _challenging = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Challenge issued for ${_detail?.name ?? "territory"}! Run this zone to claim it.',
        ),
        backgroundColor: const Color(0xFF16253B),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = _detail ??
        const TerritoryDetailModel(
          id: 1,
          name: 'Marina Beach (North)',
          areaKm2: 2.4,
          perimeterKm: 6.2,
          claimedOn: 'Nov 10, 2024',
          ownerId: '1',
          ownerUsername: 'adventurer99',
          ownerAvatar: '',
          ownerColor: '#00E5FF',
          totalRuns: 3,
          totalKm: 52.0,
          daysActive: 7,
          isOwner: true,
        );

    return Scaffold(
      backgroundColor: const Color(0xFF0C131F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0C131F),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Colors.white),
        ),
        title: Text(
          item.name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.share_outlined, color: Colors.white),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.more_vert, color: Colors.white),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Territory Map boundary preview
              Container(
                width: double.infinity,
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.3),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: OsmTurfMap(
                  showRoute: false,
                  highlightTerritoryId: item.id,
                  showUserRadar: false,
                  userColor: const Color(0xFF00E5FF),
                  isInteractive: true,
                ),
              ),

              const SizedBox(height: 20),

              // Territory Title & Claim Date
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
                '${item.areaKm2} km² • Claimed on ${item.claimedOn}',
                style: const TextStyle(
                  color: Color(0xFF8B9BB4),
                  fontSize: 13,
                ),
              ),

              const SizedBox(height: 18),

              // Owner Row
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF101828),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFF00E5FF),
                      child: const Icon(Icons.person, color: Color(0xFF101828)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '@${item.ownerUsername}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.workspace_premium,
                                  color: Color(0xFFFFD700), size: 16),
                            ],
                          ),
                          const Text(
                            'Territory Defender',
                            style: TextStyle(
                              color: Color(0xFF8B9BB4),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E5FF).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        item.isOwner ? 'YOU OWN THIS' : 'RIVAL ZONE',
                        style: const TextStyle(
                          color: Color(0xFF00E5FF),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 3-Column Stats: Total Runs | Total KM | Days Active
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF101828),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatUnit(
                      value: item.totalRuns.toString(),
                      label: 'Total Runs',
                    ),
                    Container(width: 1, height: 36, color: Colors.white12),
                    _buildStatUnit(
                      value: item.totalKm.toStringAsFixed(0),
                      label: 'Total KM',
                    ),
                    Container(width: 1, height: 36, color: Colors.white12),
                    _buildStatUnit(
                      value: item.daysActive.toString(),
                      label: 'Days Active',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // "Challenge" Action Button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _challenging ? null : _onChallenge,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: item.isOwner
                        ? const Color(0xFF16253B)
                        : const Color(0xFFFF334B),
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: item.isOwner
                          ? const Color(0xFF344054)
                          : Colors.transparent,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _challenging
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          item.isOwner ? 'Patrol Territory' : 'Challenge',
                          style: const TextStyle(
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

  Widget _buildStatUnit({required String value, required String label}) {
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
            color: Color(0xFF8B9BB4),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
