import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/app_models.dart';
import '../services/baserun_service.dart';

class ClubsScreen extends StatefulWidget {
  const ClubsScreen({super.key});

  @override
  State<ClubsScreen> createState() => _ClubsScreenState();
}

class _ClubsScreenState extends State<ClubsScreen> {
  final _service = BaseRunService();
  String _selectedTopTab = 'My Club';
  String _selectedSubTab = 'Leaderboard';
  ClubLeaderboardModel? _leaderboard;
  List<ClubModel> _clubs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadClubData();
  }

  Future<void> _loadClubData() async {
    setState(() => _loading = true);
    final clubs = await _service.getClubs();
    final lb = await _service.getClubLeaderboard(1);
    if (mounted) {
      setState(() {
        _clubs = clubs;
        _leaderboard = lb;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeClub = _clubs.isNotEmpty
        ? _clubs.first
        : const ClubModel(
            id: 1,
            name: 'Chennai Runners',
            description:
                'A community of runners exploring and claiming Chennai, one run at a time.',
            avatarUrl: '',
            color: '#E91E63',
            memberCount: 245,
            territoryCount: 12,
            totalKm: 1420.5,
            isJoined: true,
          );

    return Scaffold(
      backgroundColor: const Color(0xFF0C131F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0C131F),
        elevation: 0,
        title: const Text(
          'Clubs',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Tabs: [My Club] [Discover] [Invites]
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFF16253B),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: ['My Club', 'Discover', 'Invites'].map((tab) {
                    final active = _selectedTopTab == tab;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTopTab = tab),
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

              const SizedBox(height: 18),

              // Active Club Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF101828),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE91E63),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.groups,
                              color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeClub.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${activeClub.memberCount} Members • ${activeClub.territoryCount} Territories',
                                style: const TextStyle(
                                  color: Color(0xFF8B9BB4),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Joined',
                            style: TextStyle(
                              color: Color(0xFF00E5FF),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      activeClub.description,
                      style: const TextStyle(
                        color: Color(0xFFB8C2D1),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Sub-Tabs: [Leaderboard] [Territories] [Members]
              Row(
                children: ['Leaderboard', 'Territories', 'Members'].map((tab) {
                  final active = _selectedSubTab == tab;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedSubTab = tab),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFF16253B)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: active
                              ? const Color(0xFF00E5FF).withValues(alpha: 0.4)
                              : Colors.transparent,
                        ),
                      ),
                      child: Text(
                        tab,
                        style: TextStyle(
                          color: active ? Colors.white : const Color(0xFF8B9BB4),
                          fontSize: 13,
                          fontWeight:
                              active ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 14),

              // Ranked Leaderboard
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(color: AppTheme.lime),
                  ),
                )
              else ...[
                // Table Header: #  Member  Territories  KM
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    children: const [
                      SizedBox(
                        width: 28,
                        child: Text(
                          '#',
                          style: TextStyle(
                              color: Color(0xFF8B9BB4),
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Member',
                          style: TextStyle(
                              color: Color(0xFF8B9BB4),
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                      SizedBox(
                        width: 70,
                        child: Text(
                          'Territories',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Color(0xFF8B9BB4),
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                      SizedBox(
                        width: 50,
                        child: Text(
                          'KM',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                              color: Color(0xFF8B9BB4),
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(color: Colors.white12),

                // Members List
                ...?_leaderboard?.leaderboard.map((m) {
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: m.isCurrentUser
                          ? const Color(0xFF00E5FF).withValues(alpha: 0.12)
                          : const Color(0xFF101828),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: m.isCurrentUser
                            ? const Color(0xFF00E5FF).withValues(alpha: 0.5)
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 28,
                          child: Text(
                            '${m.rank}',
                            style: TextStyle(
                              color: m.rank == 1
                                  ? const Color(0xFFFFD700)
                                  : (m.rank == 2
                                      ? const Color(0xFFC0C0C0)
                                      : (m.rank == 3
                                          ? const Color(0xFFCD7F32)
                                          : const Color(0xFF8B9BB4))),
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: const Color(0xFF16253B),
                          child: Text(
                            m.username.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  m.username,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: m.isCurrentUser
                                        ? const Color(0xFF00E5FF)
                                        : Colors.white,
                                    fontWeight: m.isCurrentUser
                                        ? FontWeight.w900
                                        : FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              if (m.isCurrentUser) ...[
                                const SizedBox(width: 4),
                                const Icon(Icons.star,
                                    color: Color(0xFFFFD700), size: 14),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 70,
                          child: Text(
                            '${m.territories}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 50,
                          child: Text(
                            m.totalKm.toStringAsFixed(1),
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              color: Color(0xFF8B9BB4),
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
