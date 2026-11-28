import 'package:flutter/material.dart';
import 'package:run_to_claim/core/widgets/bottom_nav_bar.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/notification_center.dart';
import 'package:run_to_claim/data/services/route_proximity_service.dart';
import 'package:run_to_claim/data/services/runs_service.dart';
import 'package:run_to_claim/features/clubs/clubs_screen.dart';
import 'package:run_to_claim/features/home/home_map_screen.dart';
import 'package:run_to_claim/features/profile/profile_screen.dart';
import 'package:run_to_claim/features/run/run_launcher.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({
    super.key,
    this.initialTab = 0,
    this.initialLat,
    this.initialLng,
    this.runsService,
    this.locationService,
  });

  /// 0 = Map, 1 = Clubs, 3 = Profile (2 is the center Run action).
  final int initialTab;
  final double? initialLat;
  final double? initialLng;
  final RunsService? runsService;
  final DeviceLocationService? locationService;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _currentIndex;
  late final RunLauncher _launcher;
  final _refresh = ValueNotifier<int>(0);
  bool _startingRun = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab == 2 ? 0 : widget.initialTab;
    NotificationCenter.instance.start();
    _launcher = RunLauncher(
      runs: widget.runsService,
      location: widget.locationService,
    );
  }

  @override
  void dispose() {
    NotificationCenter.instance.stop();
    _refresh.dispose();
    super.dispose();
  }

  Future<void> _startRun([IdentifiedRoute? suggested]) async {
    if (_startingRun) return;
    setState(() => _startingRun = true);
    try {
      final started = await _launcher.launch(
        context,
        route: suggested ?? RouteProximityService().currentIdentifiedRoute,
      );
      if (started && mounted) _refresh.value++;
    } finally {
      if (mounted) setState(() => _startingRun = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final lat = widget.initialLat ?? (args?['latitude'] as num?)?.toDouble();
    final lng = widget.initialLng ?? (args?['longitude'] as num?)?.toDouble();

    return Scaffold(
      backgroundColor: const Color(0xFF0C131F),
      body: IndexedStack(
        index: switch (_currentIndex) { 1 => 1, 3 => 2, _ => 0 },
        children: [
          HomeMapScreen(
            initialLat: lat,
            initialLng: lng,
            onStartRun: _startRun,
            isStartingRun: _startingRun,
            refreshSignal: _refresh,
            locationService: widget.locationService,
          ),
          ClubsScreen(refreshSignal: _refresh),
          ProfileScreen(refreshSignal: _refresh),
        ],
      ),
      bottomNavigationBar: RunToClaimBottomNav(
        currentIndex: _currentIndex,
        isRunStarting: _startingRun,
        onTap: (index) {
          if (index == 2) {
            _startRun();
          } else {
            setState(() => _currentIndex = index);
          }
        },
        onRunPressed: () => _startRun(),
      ),
    );
  }
}
