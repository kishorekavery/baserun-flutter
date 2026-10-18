import 'package:flutter/material.dart';
import '../app_theme.dart';

class RunToClaimBottomNav extends StatelessWidget {
  const RunToClaimBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onRunPressed,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onRunPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF101828),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                index: 0,
                icon: Icons.map_outlined,
                activeIcon: Icons.map,
                label: 'Home',
              ),
              _buildNavItem(
                index: 1,
                icon: Icons.shield_outlined,
                activeIcon: Icons.shield,
                label: 'Clubs',
              ),
              // Floating Center Action Button (Run)
              GestureDetector(
                onTap: onRunPressed ?? () => onTap(2),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF334B),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF334B).withValues(alpha: 0.4),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.directions_run,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ),
              _buildNavItem(
                index: 3,
                icon: Icons.explore_outlined,
                activeIcon: Icons.explore,
                label: 'Explore',
              ),
              _buildNavItem(
                index: 4,
                icon: Icons.person_outline,
                activeIcon: Icons.person,
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final active = currentIndex == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(index),
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              active ? activeIcon : icon,
              color: active ? AppTheme.cyan : const Color(0xFF8B9BB4),
              size: 22,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: active ? AppTheme.cyan : const Color(0xFF8B9BB4),
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
