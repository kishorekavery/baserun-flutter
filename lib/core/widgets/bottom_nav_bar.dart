import 'package:flutter/material.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';

class RunToClaimBottomNav extends StatelessWidget {
  const RunToClaimBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onRunPressed,
    this.isRunStarting = false,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onRunPressed;
  final bool isRunStarting;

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
                icon: Icons.groups_outlined,
                activeIcon: Icons.groups,
                label: 'Clubs',
              ),
              // Floating Center Action Button (Run) with Base Run Logo
              GestureDetector(
                key: const Key('bottom_nav_run_btn'),
                onTap: isRunStarting ? null : (onRunPressed ?? () => onTap(2)),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFF101828),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFF334B),
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF334B).withValues(alpha: 0.5),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: isRunStarting
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : ClipOval(
                          child: Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: Image.asset(
                              'assets/images/app_icon_dark.png',
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.directions_run,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              _buildNavItem(
                index: 3,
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
