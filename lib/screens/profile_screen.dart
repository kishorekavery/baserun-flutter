import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/app_models.dart';
import '../models/auth_models.dart';
import '../services/auth_service.dart';
import '../services/baserun_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  final _baseService = BaseRunService();

  UserProfileModel? _profile;
  List<AchievementModel> _achievements = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    try {
      final p = await _authService.getProfile();
      final a = await _baseService.getUserAchievements(p.id.toString());
      if (mounted) {
        setState(() {
          _profile = p;
          _achievements = a;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = _profile ??
        const UserProfileModel(
          id: 1,
          username: 'adventurer99',
          email: 'adventurer@example.com',
          firstName: 'Alex',
          lastName: 'Runner',
          avatarUrl: '',
          city: 'Chennai, India',
          territoryColor: '#00E5FF',
          totalTerritories: 5,
          totalKm: 76.2,
          totalRuns: 12,
          clubId: 1,
          clubName: 'Chennai Runners',
        );

    return Scaffold(
      backgroundColor: const Color(0xFF0C131F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0C131F),
        elevation: 0,
        title: const Text(
          'Profile',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/profile-setup'),
            icon: const Icon(Icons.edit_outlined, color: Colors.white),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.lime),
            )
          : SafeArea(
              child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),

              // Runner Avatar with Territory Color Halo
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF00E5FF),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: const CircleAvatar(
                  backgroundColor: Color(0xFF16253B),
                  child: Icon(Icons.person, color: Color(0xFF00E5FF), size: 48),
                ),
              ),

              const SizedBox(height: 14),

              // Username + Gold Crown
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    user.username,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.workspace_premium,
                      color: Color(0xFFFFD700), size: 20),
                ],
              ),

              const SizedBox(height: 4),

              Text(
                user.city.isNotEmpty ? user.city : 'Chennai, India',
                style: const TextStyle(
                  color: Color(0xFF8B9BB4),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(height: 22),

              // Stats Row: Territories | Total KM | Runs
              Container(
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFF101828),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatUnit(
                      value: '${user.totalTerritories}',
                      label: 'Territories',
                    ),
                    Container(width: 1, height: 36, color: Colors.white12),
                    _buildStatUnit(
                      value: '${user.totalKm}',
                      label: 'Total KM',
                    ),
                    Container(width: 1, height: 36, color: Colors.white12),
                    _buildStatUnit(
                      value: '${user.totalRuns}',
                      label: 'Runs',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // Action List Items
              _buildMenuItem(
                icon: Icons.outlined_flag,
                title: 'My Territories',
                subtitle: '${user.totalTerritories} active turf zones',
                onTap: () {},
              ),
              _buildMenuItem(
                icon: Icons.directions_run,
                title: 'My Runs',
                subtitle: '${user.totalRuns} recorded runs',
                onTap: () {},
              ),
              _buildMenuItem(
                icon: Icons.groups_outlined,
                title: 'My Club',
                subtitle: user.clubName ?? 'Chennai Runners',
                onTap: () {},
              ),
              _buildMenuItem(
                icon: Icons.emoji_events_outlined,
                title: 'Achievements',
                subtitle: '${_achievements.length} Badges Unlocked',
                onTap: () {},
              ),
              _buildMenuItem(
                icon: Icons.bar_chart,
                title: 'Statistics',
                subtitle: 'Pace, heart rate, turf dominance',
                onTap: () {},
              ),
              _buildMenuItem(
                icon: Icons.tune,
                title: 'Identity & Swatch Settings',
                subtitle: 'Pick runner handle and map territory color',
                onTap: () => Navigator.pushNamed(context, '/profile-setup'),
              ),

              const SizedBox(height: 14),

              // Logout Button
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout, color: Colors.redAccent, size: 18),
                  label: const Text(
                    'Log Out',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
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

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Material(
        color: const Color(0xFF101828),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFF16253B),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppTheme.cyan, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Color(0xFF8B9BB4),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: Color(0xFF8B9BB4),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
