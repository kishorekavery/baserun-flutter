import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/widgets/osm_turf_map.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/territories_service.dart';

class LocationPermissionScreen extends StatefulWidget {
  const LocationPermissionScreen({
    super.key,
    this.locationService,
    this.territoriesService,
  });

  final DeviceLocationService? locationService;
  final TerritoriesService? territoriesService;

  @override
  State<LocationPermissionScreen> createState() =>
      _LocationPermissionScreenState();
}

class _LocationPermissionScreenState extends State<LocationPermissionScreen> {
  late final TerritoriesService _territories;
  late final DeviceLocationService _locationService;
  int? _nearbyCount;
  bool _isChecking = false;
  Position? _devicePosition;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _locationService = widget.locationService ?? DeviceLocationService();
    _territories = widget.territoriesService ?? TerritoriesService();
    _checkLocationStatus();
  }

  Future<void> _checkLocationStatus() async {
    final alreadyEnabled = await _locationService.hasLocationBeenEnabled();
    if (alreadyEnabled && mounted) {
      // If location is enabled once, ensure position is ready and bypass to /home
      Position? pos = _locationService.currentPosition;
      if (pos == null) {
        try {
          pos = await _locationService.getCurrentPosition(
            timeout: const Duration(seconds: 3),
          );
        } catch (_) {}
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _proceed(position: pos);
        }
      });
      return;
    }
    _initialCheck();
  }

  Future<void> _initialCheck() async {
    // If location is already available from previous access
    final existing = _locationService.currentPosition;
    if (existing != null) {
      if (mounted) {
        setState(() => _devicePosition = existing);
      }
      await _loadNearby(lat: existing.latitude, lng: existing.longitude);
      return;
    }

    final restored = await _locationService.restoreLastKnownPosition();
    if (restored != null) {
      await _loadNearby(lat: restored.latitude, lng: restored.longitude);
    }
  }

  Future<void> _loadNearby({required double lat, required double lng}) async {
    try {
      final res = await _territories.getNearbyTerritories(
        lat: lat,
        lng: lng,
        radiusKm: 5.0,
      );
      if (mounted) setState(() => _nearbyCount = res.totalNearby);
    } catch (_) {
      // The count is a nice-to-have; leave it hidden on failure.
    }
  }

  Future<void> _onEnableLocationAccess() async {
    setState(() {
      _isChecking = true;
      _statusMessage = 'Requesting permission and checking device GPS...';
    });

    final result =
        await _locationService.requestLocationAccessAndGetCurrentPosition();

    if (!mounted) return;

    setState(() => _isChecking = false);

    if (result.granted) {
      final pos = result.position;
      if (pos != null) {
        setState(() {
          _devicePosition = pos;
          _statusMessage = 'Location found';
        });

        // Query territories at the mobile device's actual GPS location
        await _loadNearby(lat: pos.latitude, lng: pos.longitude);

        if (!mounted) return;

        if (_nearbyCount != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Location found — $_nearbyCount ${_nearbyCount == 1 ? 'territory' : 'territories'} nearby',
              ),
              backgroundColor: const Color(0xFF16794B),
              duration: const Duration(seconds: 2),
            ),
          );
        }

        // Brief delay so the user sees the confirmation before proceeding
        await Future.delayed(const Duration(milliseconds: 600));
        if (!mounted) return;
        _proceed(position: pos);
      } else {
        // Permission granted, proceed
        _proceed();
      }
    } else if (!result.serviceEnabled) {
      _showServiceDisabledDialog();
    } else if (result.permission == LocationPermission.deniedForever) {
      _showPermissionDeniedForeverDialog();
    } else {
      // Permission denied by user
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.errorMessage ??
                'Location permission is required to track runs and claim turf.',
          ),
          backgroundColor: const Color(0xFFE91E63),
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: _onEnableLocationAccess,
          ),
        ),
      );
    }
  }

  void _showServiceDisabledDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Location Services Disabled'),
        content: const Text(
          'GPS location services are turned off on your mobile device. Please enable location services in device settings to detect nearby territories.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _locationService.openLocationSettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.lime,
              foregroundColor: AppTheme.navy,
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _showPermissionDeniedForeverDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Location Permission Required'),
        content: const Text(
          'Location access is permanently denied. To track your runs and claim territories, please enable location permission in App Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _locationService.openAppSettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.lime,
              foregroundColor: AppTheme.navy,
            ),
            child: const Text('Open App Settings'),
          ),
        ],
      ),
    );
  }

  void _proceed({Position? position}) {
    final pos = position ?? _devicePosition ?? _locationService.currentPosition;
    Navigator.pushReplacementNamed(
      context,
      '/home',
      arguments: pos != null
          ? {
              'latitude': pos.latitude,
              'longitude': pos.longitude,
            }
          : null,
    );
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
            onPressed: () => _proceed(),
            child: const Text(
              'Skip',
              style: TextStyle(
                color: AppTheme.muted,
                fontWeight: FontWeight.w600,
              ),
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

                  const SizedBox(height: 24),

                  // Map Preview with live device coordinates and route to running traces
                  Builder(
                    builder: (context) {
                      final pos =
                          _devicePosition ?? _locationService.currentPosition;
                      final lat = pos?.latitude ??
                          DeviceLocationService.defaultLatitude;
                      final lng = pos?.longitude ??
                          DeviceLocationService.defaultLongitude;
                      final userPt = LatLng(lat, lng);

                      return Container(
                        width: double.infinity,
                        height: 190,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F6FA),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2EAF2)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: OsmTurfMap(
                          key: _devicePosition != null
                              ? ValueKey(
                                  '${_devicePosition!.latitude}_${_devicePosition!.longitude}')
                              : null,
                          userLocation: pos != null ? userPt : null,
                          initialCenter: userPt,
                          isInteractive: false,
                          initialZoom: pos != null ? 15.0 : 12.0,
                          isDarkMode: false,
                          showUserRadar: pos != null,
                        ),
                      );
                    },
                  ),

                  if (_devicePosition != null || _statusMessage != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F7FA),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF80DEEA)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _devicePosition != null
                                ? Icons.gps_fixed
                                : Icons.my_location,
                            size: 15,
                            color: const Color(0xFF00838F),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _devicePosition != null
                                  ? 'Location found'
                                  : _statusMessage ?? '',
                              style: const TextStyle(
                                color: Color(0xFF00838F),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Permission Benefits Checklist
                  _buildBenefitRow('Track your runs with GPS'),
                  const SizedBox(height: 14),
                  _buildBenefitRow(
                    _nearbyCount == null
                        ? 'Show territories near you'
                        : 'Show nearby territories ($_nearbyCount within 5 km)',
                  ),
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
                      onPressed: _isChecking ? null : _onEnableLocationAccess,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.lime,
                        foregroundColor: AppTheme.navy,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _isChecking
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppTheme.navy,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Checking Location...',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            )
                          : const Text(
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
                    onPressed: () => _proceed(),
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
