import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../services/baserun_service.dart';
import '../widgets/osm_turf_map.dart';

class LocationPermissionScreen extends StatefulWidget {
  const LocationPermissionScreen({super.key});

  @override
  State<LocationPermissionScreen> createState() =>
      _LocationPermissionScreenState();
}

class _LocationPermissionScreenState extends State<LocationPermissionScreen> {
  final _service = BaseRunService();
  int _nearbyCount = 2;

  @override
  void initState() {
    super.initState();
    _loadNearby();
  }

  Future<void> _loadNearby() async {
    final territories = await _service.getNearbyTerritories();
    if (mounted) {
      setState(() => _nearbyCount = territories.length);
    }
  }

  void _proceed() {
    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _proceed,
            child: const Text(
              'Skip',
              style: TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Blue Location Pin Icon
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE0F7FA),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.location_on,
                      color: Color(0xFF00ACC1),
                      size: 38,
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Enable Location',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.navy,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'We need your location to track your runs and claim territories.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.muted,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // OpenStreetMap Radar Wave Preview
                  Container(
                    width: double.infinity,
                    height: 190,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F6FA),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2EAF2)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: const OsmTurfMap(
                      isInteractive: false,
                      initialZoom: 13.0,
                      isDarkMode: false,
                      showUserRadar: true,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Permission Benefits Checklist
                  _buildBenefitRow('Track your runs with GPS'),
                  const SizedBox(height: 14),
                  _buildBenefitRow(
                      'Show nearby territories ($_nearbyCount found nearby)'),
                  const SizedBox(height: 14),
                  _buildBenefitRow('Unlock local challenges'),
                  const SizedBox(height: 14),
                  _buildBenefitRow('Your data stays private'),

                  const SizedBox(height: 32),

                  // Green "Enable Location" Button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _proceed,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.lime,
                        foregroundColor: AppTheme.navy,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Enable Location',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextButton(
                    onPressed: _proceed,
                    child: const Text(
                      'Not Now',
                      style: TextStyle(
                        color: AppTheme.muted,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBenefitRow(String title) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: Color(0xFFE8F5E9),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check,
            color: Color(0xFF16794B),
            size: 15,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppTheme.navy,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

