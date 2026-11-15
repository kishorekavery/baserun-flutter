import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show LatLngBounds;
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/core/widgets/osm_turf_map.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/home_map_response.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/notification_center.dart';
import 'package:run_to_claim/data/services/heading_service.dart';
import 'package:run_to_claim/data/services/route_proximity_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/data/services/territories_service.dart';

class HomeMapScreen extends StatefulWidget {
  const HomeMapScreen({
    super.key,
    this.onStartRun,
    this.isStartingRun = false,
    this.refreshSignal,
    this.territoriesService,
    this.proximityService,
    this.locationService,
    this.headingService,
    this.initialLat,
    this.initialLng,
  });

  /// Called with the suggested route (if any) when "Start Run" is tapped.
  final void Function(IdentifiedRoute? route)? onStartRun;
  final bool isStartingRun;

  /// Ticks whenever the shell wants the map data reloaded (e.g. after a run).
  final Listenable? refreshSignal;
  final TerritoriesService? territoriesService;
  final RouteProximityService? proximityService;
  final DeviceLocationService? locationService;
  final HeadingService? headingService;
  final double? initialLat;
  final double? initialLng;

  @override
  State<HomeMapScreen> createState() => _HomeMapScreenState();
}

class _HomeMapScreenState extends State<HomeMapScreen> {
  /// Reload territories once the runner has moved this far.
  static const double _reloadDistanceM = 300;

  late final TerritoriesService _territories;
  late final RouteProximityService _proximity;
  late final DeviceLocationService _location;

  HomeMapResponse? _mapData;
  bool _loadingMap = false;
  String? _mapError;
  bool _hasLocationPermission = true;

  LatLng? _currentLocation;
  LatLng? _lastLoadedAt;

  /// What's on screen, and the (padded) area the current data covers.
  LatLngBounds? _viewport;
  LatLngBounds? _loadedBounds;
  int _loadSeq = 0;
  IdentifiedRoute? _route;
  String? _directionsRouteId;
  List<LatLng>? _streetConnector;
  StreamSubscription<Position>? _positionSub;

  @override
  void initState() {
    super.initState();
    _territories = widget.territoriesService ?? TerritoriesService();
    _proximity = widget.proximityService ?? RouteProximityService();
    _location = widget.locationService ?? DeviceLocationService();

    final pos = _location.currentPosition;
    if (widget.initialLat != null && widget.initialLng != null) {
      _currentLocation = LatLng(widget.initialLat!, widget.initialLng!);
    } else if (pos != null) {
      _currentLocation = LatLng(pos.latitude, pos.longitude);
    }

    widget.refreshSignal?.addListener(_onRefreshRequested);
    _positionSub = _location.positionStream.listen(
      (p) => _applyLocation(LatLng(p.latitude, p.longitude)),
    );
    _loadHomeMap();
    _syncLiveLocation();
  }

  @override
  void didUpdateWidget(covariant HomeMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal?.removeListener(_onRefreshRequested);
      widget.refreshSignal?.addListener(_onRefreshRequested);
    }
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_onRefreshRequested);
    _positionSub?.cancel();
    super.dispose();
  }

  void _onRefreshRequested() => _loadHomeMap();

  Future<void> _syncLiveLocation() async {
    final granted = await _location.isLocationPermissionGranted();
    if (!mounted) return;
    setState(() => _hasLocationPermission = granted);
    if (!granted) {
      // Fall back to the last position we stored, if any.
      final restored = await _location.restoreLastKnownPosition();
      if (restored != null && mounted) {
        _applyLocation(LatLng(restored.latitude, restored.longitude));
      }
      return;
    }
    final fresh = await _location.getCurrentPosition();
    if (fresh != null && mounted) {
      _applyLocation(LatLng(fresh.latitude, fresh.longitude));
    }
  }

  Future<void> _requestLocation() async {
    final result = await _location.requestLocationAccessAndGetCurrentPosition();
    if (!mounted) return;
    if (result.granted) {
      setState(() => _hasLocationPermission = true);
      final pos = result.position;
      if (pos != null) _applyLocation(LatLng(pos.latitude, pos.longitude));
    } else if (result.permission == LocationPermission.deniedForever) {
      await _location.openAppSettings();
    } else if (!result.serviceEnabled) {
      await _location.openLocationSettings();
    }
  }

  /// False while another screen (e.g. the run screen) covers the shell, so
  /// the map doesn't reload or fetch directions on every run GPS fix.
  bool get _isVisible => ModalRoute.of(context)?.isCurrent ?? true;

  void _applyLocation(LatLng loc) {
    if (!mounted) return;
    if (!_isVisible) {
      _currentLocation = loc;
      return;
    }
    final previous = _currentLocation;
    setState(() => _currentLocation = loc);
    final needsReload = _lastLoadedAt == null ||
        Geo.metersBetween(_lastLoadedAt!, loc) > _reloadDistanceM;
    if (needsReload) {
      _loadHomeMap();
    } else if (previous == null || Geo.metersBetween(previous, loc) > 25) {
      _updateRoute();
    }
  }

  void _onViewportChanged(LatLngBounds bounds) {
    _viewport = bounds;
    final loaded = _loadedBounds;
    if (loaded == null || !loaded.containsBounds(bounds)) _loadHomeMap();
  }

  /// Pads the viewport by half its size on each side so small pans don't
  /// trigger a reload.
  static LatLngBounds _padded(LatLngBounds b) {
    final dLat = (b.north - b.south) / 2;
    final dLng = (b.east - b.west) / 2;
    return LatLngBounds(
      LatLng((b.south - dLat).clamp(-90, 90), (b.west - dLng).clamp(-180, 180)),
      LatLng((b.north + dLat).clamp(-90, 90), (b.east + dLng).clamp(-180, 180)),
    );
  }

  Future<void> _loadHomeMap() async {
    final loc = _currentLocation;
    final area = _viewport == null ? null : _padded(_viewport!);
    final seq = ++_loadSeq;
    setState(() {
      _loadingMap = true;
      _mapError = null;
    });
    try {
      final data = await _territories.getHomeMap(
        userId: SessionService.instance.userId,
        lat: loc?.latitude,
        lng: loc?.longitude,
        minLat: area?.south,
        minLng: area?.west,
        maxLat: area?.north,
        maxLng: area?.east,
      );
      // A newer request (the runner kept panning) supersedes this one.
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _mapData = data;
        _lastLoadedAt = loc;
        _loadedBounds = area;
        _loadingMap = false;
      });
      _updateRoute();
    } catch (e) {
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _loadingMap = false;
        _mapError = friendlyError(e);
      });
    }
  }

  void _updateRoute() {
    final loc = _currentLocation;
    if (loc == null) return;
    final route = _proximity.identifyNearestRoute(
      loc.latitude,
      loc.longitude,
      territories: _mapData?.territories,
    );
    if (route == null) {
      setState(() => _route = null);
      return;
    }
    // Keep the street directions we already have for this territory instead
    // of flashing back to the straight-line fallback on every GPS update.
    final sameTarget = route.id == _directionsRouteId;
    setState(() {
      _route = sameTarget && _streetConnector != null
          ? route.copyWith(connectorPath: _streetConnector)
          : route;
    });
    if (!sameTarget) {
      _directionsRouteId = route.id;
      _streetConnector = null;
      _fetchDirections(loc, route);
    }
  }

  Future<void> _fetchDirections(LatLng from, IdentifiedRoute route) async {
    if (route.distanceKm < 0.03) return; // already on the trace
    final target = route.connectorPath.isNotEmpty
        ? route.connectorPath.last
        : route.pathPoints.first;
    final street = await _proximity.fetchMapboxWalkingRoute(
      startLat: from.latitude,
      startLng: from.longitude,
      targetPoint: target,
    );
    if (street.isNotEmpty && mounted && _route?.id == route.id) {
      _streetConnector = street;
      setState(() => _route = _route!.copyWith(connectorPath: street));
    }
  }

  Future<void> _openTerritory(int id) async {
    await Navigator.pushNamed(
      context,
      '/territory-detail',
      arguments: {'territoryId': id},
    );
    if (mounted) _loadHomeMap();
  }

  @override
  Widget build(BuildContext context) {
    final loc = _currentLocation;
    final data = _mapData;

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: OsmTurfMap(
              userLocation: loc,
              initialCenter: loc ??
                  const LatLng(
                    DeviceLocationService.defaultLatitude,
                    DeviceLocationService.defaultLongitude,
                  ),
              routePoints: _route?.pathPoints,
              connectorRoutePoints: _route?.connectorPath,
              distanceToTraceKm: _route?.distanceKm,
              territories: data?.territories,
              showUserRadar: loc != null,
              showHeading: true,
              headingService: widget.headingService,
              userColor: AppTheme.fromHex(
                  SessionService.instance.user?.territoryColor),
              onTerritoryTapped: _openTerritory,
              onViewportChanged: _onViewportChanged,
              autoFitBounds: _route != null,
              controlsTop: 150,
            ),
          ),
          _buildHeader(data),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_mapError != null) _buildErrorBanner(),
                if (!_hasLocationPermission) _buildLocationBanner(),
                _buildLegend(),
                const SizedBox(height: 12),
                _buildRunCard(data),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(HomeMapResponse? data) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.darkBackground.withValues(alpha: 0.92),
              AppTheme.darkBackground.withValues(alpha: 0),
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/images/app_icon_dark.png',
                        width: 28,
                        height: 28,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.directions_run,
                            color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'BASER',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    if (_loadingMap)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.neonCyan,
                        ),
                      )
                    else
                      IconButton(
                        tooltip: 'Refresh map',
                        onPressed: _loadHomeMap,
                        icon: const Icon(Icons.refresh, color: Colors.white),
                      ),
                    const _NotificationBell(),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _StatPill(
                      icon: Icons.shield,
                      color: AppTheme.neonCyan,
                      label: 'Yours',
                      value: data?.userTerritoriesCount,
                    ),
                    const SizedBox(width: 8),
                    _StatPill(
                      icon: Icons.groups,
                      color: const Color(0xFFE91E63),
                      label: 'Club',
                      value: data?.clubTerritoriesCount,
                    ),
                    const SizedBox(width: 8),
                    _StatPill(
                      icon: Icons.directions_run,
                      color: AppTheme.neonLime,
                      label: 'Runners',
                      value: data?.activeRunnersNearby,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner() {
    return _Banner(
      icon: Icons.cloud_off,
      color: Colors.redAccent,
      text: _mapError!,
      actionLabel: 'Retry',
      onAction: _loadHomeMap,
    );
  }

  Widget _buildLocationBanner() {
    return _Banner(
      icon: Icons.location_off,
      color: AppTheme.gold,
      text: 'Turn on location to see territories around you and track runs.',
      actionLabel: 'Enable',
      onAction: _requestLocation,
    );
  }

  Widget _buildLegend() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _LegendItem(
            label: 'Your color',
            color:
                AppTheme.fromHex(SessionService.instance.user?.territoryColor),
            icon: Icons.square_rounded,
          ),
          const _LegendItem(
            label: 'Tap a zone for details',
            color: Color(0xFFCFD6E0),
            icon: Icons.touch_app_outlined,
          ),
          if (_route != null)
            const _LegendItem(
              label: 'Directions',
              color: Color(0xFFFF9100),
              icon: Icons.timeline,
            ),
        ],
      ),
    );
  }

  Widget _buildRunCard(HomeMapResponse? data) {
    final route = _route;
    final subtitle = route != null
        ? 'Nearest territory: ${route.name} • ${_formatDistance(route.distanceKm)} away'
        : 'Run a loop and finish where you started to claim the area as your base.';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ready to Run?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 13),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              key: const Key('home_start_run_button'),
              onPressed: widget.isStartingRun || widget.onStartRun == null
                  ? null
                  : () => widget.onStartRun!(route),
              icon: widget.isStartingRun
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.navy,
                      ),
                    )
                  : const Icon(Icons.play_arrow_rounded, size: 26),
              label: Text(
                widget.isStartingRun ? 'Starting…' : 'Start Run',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.lime,
                foregroundColor: AppTheme.navy,
                disabledBackgroundColor: AppTheme.lime.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatDistance(double km) =>
      km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final int? value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.darkSurfaceAlt.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(
              value?.toString() ?? '–',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFFB8C2D1), fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(
      {required this.label, required this.color, required this.icon});

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFCFD6E0),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.color,
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final Color color;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white, fontSize: 12.5),
            ),
          ),
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}

class _NotificationBell extends StatelessWidget {
  const _NotificationBell();

  @override
  Widget build(BuildContext context) {
    final center = NotificationCenter.instance;
    return ListenableBuilder(
      listenable: center,
      builder: (context, _) {
        final count = center.unread;
        return IconButton(
          key: const Key('notification_bell'),
          tooltip: count > 0 ? '$count unread notifications' : 'Notifications',
          onPressed: () async {
            await Navigator.pushNamed(context, '/notifications');
            center.refresh();
          },
          icon: Badge(
            isLabelVisible: count > 0,
            label: Text(count > 99 ? '99+' : '$count'),
            backgroundColor: AppTheme.danger,
            child: Icon(
              count > 0 ? Icons.notifications : Icons.notifications_none,
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }
}
