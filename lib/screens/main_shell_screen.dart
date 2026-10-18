import 'package:flutter/material.dart';
import '../widgets/bottom_nav_bar.dart';
import 'clubs_screen.dart';
import 'home_map_screen.dart';
import 'profile_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab;
  }

  void _onRunPressed() {
    Navigator.pushNamed(context, '/run-in-progress');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C131F),
      body: IndexedStack(
        index: _currentIndex == 2 ? 0 : _currentIndex,
        children: [
          HomeMapScreen(onStartRun: _onRunPressed),
          const ClubsScreen(),
          const SizedBox.shrink(),
          HomeMapScreen(onStartRun: _onRunPressed),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: RunToClaimBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 2) {
            _onRunPressed();
          } else {
            setState(() => _currentIndex = index);
          }
        },
        onRunPressed: _onRunPressed,
      ),
    );
  }
}
