import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/home_map_territory.dart';
import 'package:run_to_claim/data/services/heading_service.dart';

/// Mapbox (or OSM fallback) map that renders territories, planned routes,
/// live run traces and the runner's position.
class OsmTurfMap extends StatefulWidget {
  const OsmTurfMap({
    super.key,
    this.initialCenter = const LatLng(13.0827, 80.2707),
    this.initialZoom = 15.0,
    this.highlightTerritoryId,
    this.highlightPolygon,
    this.highlightColor,
    this.showUserRadar = true,
    this.userColor = AppTheme.neonCyan,
    this.territories,
    this.isInteractive = true,
    this.isDarkMode = true,
    this.onTerritoryTapped,
    this.userLocation,
    this.routePoints,
    this.connectorRoutePoints,
    this.liveRunTrace,
    this.distanceToTraceKm,
    this.autoFitBounds = false,
    this.baseOrigin,
    this.baseTerritoryPolygon,
    this.isLoopClosed = false,
    this.showControls = true,
    this.controlsTop = 70,
    this.followUser = false,
    this.showHeading = false,
    this.headingService,
    this.onViewportChanged,
  });

  final LatLng initialCenter;
  final double initialZoom;
  final int? highlightTerritoryId;

  /// A standalone polygon to emphasise (e.g. a claimed or inspected territory).
  final List<LatLng>? highlightPolygon;
  final Color? highlightColor;
  final bool showUserRadar;
  final Color userColor;
  final List<HomeMapTerritory>? territories;
  final bool isInteractive;
  final bool isDarkMode;
  final ValueChanged<int>? onTerritoryTapped;
  final LatLng? userLocation;

  /// Suggested route to run (e.g. a territory perimeter).
  final List<LatLng>? routePoints;

  /// Walking directions from the runner to [routePoints].
  final List<LatLng>? connectorRoutePoints;

  /// The GPS breadcrumbs recorded during the current run.
  final List<LatLng>? liveRunTrace;
  final double? distanceToTraceKm;
  final bool autoFitBounds;
  final LatLng? baseOrigin;
  final List<LatLng>? baseTerritoryPolygon;
  final bool isLoopClosed;
  final bool showControls;
  final double controlsTop;

  /// Keep the camera on [userLocation] as it moves (used while running).
  final bool followUser;

  /// Draw a direction beam on the runner and offer a heading-up compass mode.
  final bool showHeading;
  final HeadingService? headingService;

  /// Visible bounds once the map settles after a pan/zoom (debounced).
  final ValueChanged<LatLngBounds>? onViewportChanged;

  @override
  State<OsmTurfMap> createState() => _OsmTurfMapState();
}

enum MapboxMapStyle {
  dark('dark-v11', 'Dark', Icons.dark_mode),
  streets('streets-v12', 'Streets', Icons.light_mode),
  satellite('satellite-streets-v12', 'Satellite', Icons.satellite_alt),
  outdoors('outdoors-v12', 'Outdoors', Icons.terrain);

  const MapboxMapStyle(this.styleId, this.displayName, this.icon);
  final String styleId;
  final String displayName;
  final IconData icon;
}

class _OsmTurfMapState extends State<OsmTurfMap> {
  late final MapController _mapController;
  late MapboxMapStyle _style;
  final LayerHitNotifier<int> _hitNotifier = ValueNotifier(null);
  bool _mapReady = false;
  bool _userMovedCamera = false;

  StreamSubscription<HeadingReading>? _headingSub;
  Timer? _viewportDebounce;

  /// Heading updates arrive ~15x/s; only the beam listens to this, so they
  /// don't rebuild (and re-project) the map layers.
  final ValueNotifier<HeadingReading?> _headingValue = ValueNotifier(null);
  HeadingReading? get _heading => _headingValue.value;

  // Layer widgets are reused until their inputs change: rebuilding a
  // PolygonLayer discards flutter_map's projection/simplification cache.
  List<Object?>? _polygonSig, _polylineSig, _markerSig;
  Widget? _polygonLayer, _polylineLayer, _markerLayer;

  /// Parsed territory boundaries, keyed by id, for the current territories.
  final Map<int, List<LatLng>> _rings = {};
  List<HomeMapTerritory>? _ringsSource;

  /// Heading-up mode: the map turns so the runner's facing direction is up.
  bool _followHeading = false;

  bool get _darkMode => _style == MapboxMapStyle.dark;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _style = widget.isDarkMode ? MapboxMapStyle.dark : MapboxMapStyle.streets;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncHeadingSubscription();
  }

  /// Sensors only run while this map is on screen: TickerMode is disabled for
  /// hidden IndexedStack tabs and for routes covered by another page.
  void _syncHeadingSubscription() {
    final active = widget.showHeading && TickerMode.valuesOf(context).enabled;
    if (active && _headingSub == null) {
      final service = widget.headingService ?? HeadingService.instance;
      _headingValue.value = service.latest;
      _headingSub = service.headings.listen(_onHeading);
    } else if (!active && _headingSub != null) {
      _headingSub!.cancel();
      _headingSub = null;
    }
  }

  void _onHeading(HeadingReading reading) {
    if (!mounted) return;
    final previous = _heading;
    _headingValue.value = reading;
    // Rebuild only when the compass button / calibration hint must change.
    if (previous == null ||
        previous.needsCalibration != reading.needsCalibration) {
      setState(() {});
    }
    if (_followHeading && _mapReady) {
      try {
        _mapController.rotate(-reading.degrees);
      } catch (_) {}
    }
  }

  void _toggleHeadingMode() {
    setState(() => _followHeading = !_followHeading);
    try {
      _mapController.rotate(_followHeading ? -(_heading?.degrees ?? 0) : 0);
    } catch (_) {}
  }

  @override
  void dispose() {
    _headingSub?.cancel();
    _viewportDebounce?.cancel();
    _headingValue.dispose();
    _hitNotifier.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant OsmTurfMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showHeading != widget.showHeading) _syncHeadingSubscription();
    if (!_mapReady) return;
    // First GPS fix arrived after the map was built: jump to the runner.
    if (oldWidget.userLocation == null &&
        widget.userLocation != null &&
        !_userMovedCamera &&
        !widget.autoFitBounds) {
      _safeMove(widget.userLocation!, widget.initialZoom);
      return;
    }
    if (widget.followUser &&
        !_userMovedCamera &&
        widget.userLocation != null &&
        widget.userLocation != oldWidget.userLocation) {
      _safeMove(widget.userLocation!, _mapController.camera.zoom);
      return;
    }
    if (widget.autoFitBounds &&
        !_userMovedCamera &&
        (!_sameList(widget.routePoints, oldWidget.routePoints) ||
            !_sameList(
                widget.connectorRoutePoints, oldWidget.connectorRoutePoints) ||
            !_sameList(widget.highlightPolygon, oldWidget.highlightPolygon) ||
            !_sameList(
                widget.baseTerritoryPolygon, oldWidget.baseTerritoryPolygon) ||
            _movedFar(oldWidget.userLocation, widget.userLocation))) {
      _fitBounds();
    }
  }

  static bool _sameList(List<LatLng>? a, List<LatLng>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null) return a == b;
    return a.length == b.length &&
        (a.isEmpty || (a.first == b.first && a.last == b.last));
  }

  static bool _movedFar(LatLng? a, LatLng? b) {
    if (a == null || b == null) return a != b;
    return Geo.metersBetween(a, b) > 50;
  }

  void _onMapReady() {
    _mapReady = true;
    if (widget.autoFitBounds) _fitBounds();
    _scheduleViewportReport();
  }

  void _scheduleViewportReport() {
    if (widget.onViewportChanged == null) return;
    _viewportDebounce?.cancel();
    _viewportDebounce = Timer(const Duration(milliseconds: 600), () {
      if (!mounted || !_mapReady) return;
      try {
        widget.onViewportChanged!(_mapController.camera.visibleBounds);
      } catch (_) {}
    });
  }

  void _safeMove(LatLng center, double zoom) {
    try {
      _mapController.move(center, zoom);
    } catch (_) {}
  }

  void _fitBounds() {
    final pts = <LatLng>[
      if (widget.userLocation != null) widget.userLocation!,
      if (widget.baseOrigin != null) widget.baseOrigin!,
      ...?widget.routePoints,
      ...?widget.connectorRoutePoints,
      ...?widget.baseTerritoryPolygon,
      ...?widget.highlightPolygon,
    ];

    if (pts.length >= 2) {
      final bounds = LatLngBounds.fromPoints(pts);
      // A degenerate box (all points equal) can't be fitted.
      if (bounds.north - bounds.south < 1e-6 &&
          bounds.east - bounds.west < 1e-6) {
        _safeMove(pts.first, widget.initialZoom);
        return;
      }
      try {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.all(48),
            maxZoom: 17,
          ),
        );
      } catch (_) {}
    } else if (pts.isNotEmpty) {
      _safeMove(pts.first, widget.initialZoom);
    }
  }

  List<LatLng> _ring(HomeMapTerritory t) {
    if (!identical(_ringsSource, widget.territories)) {
      _ringsSource = widget.territories;
      _rings.clear();
    }
    return _rings.putIfAbsent(t.id, () => Geo.parseWkt(t.polygonWkt));
  }

  static String? _listSig(List<LatLng>? l) => l == null
      ? null
      : '${identityHashCode(l)}:${l.length}:${l.isEmpty ? '' : l.last}';

  List<Polygon<int>> _buildTerritoryPolygons() {
    final polygons = <Polygon<int>>[];

    for (final t in widget.territories ?? const <HomeMapTerritory>[]) {
      final pts = _ring(t);
      if (pts.length < 3) continue;
      final color = AppTheme.fromHex(t.ownerColor);
      final isSelected = widget.highlightTerritoryId == t.id;
      polygons.add(
        Polygon<int>(
          points: pts,
          hitValue: t.id,
          color: color.withValues(alpha: isSelected ? 0.40 : 0.22),
          borderColor: color,
          borderStrokeWidth: isSelected ? 3.0 : 1.8,
        ),
      );
    }

    if (widget.highlightPolygon != null &&
        widget.highlightPolygon!.length >= 3) {
      final color = widget.highlightColor ?? widget.userColor;
      polygons.add(
        Polygon<int>(
          points: widget.highlightPolygon!,
          color: color.withValues(alpha: 0.38),
          borderColor: color,
          borderStrokeWidth: 3.0,
        ),
      );
    }

    if (widget.baseTerritoryPolygon != null &&
        widget.baseTerritoryPolygon!.length >= 3) {
      polygons.add(
        Polygon<int>(
          points: widget.baseTerritoryPolygon!,
          color: widget.userColor
              .withValues(alpha: widget.isLoopClosed ? 0.38 : 0.18),
          borderColor: widget.userColor,
          borderStrokeWidth: widget.isLoopClosed ? 3.5 : 1.5,
        ),
      );
    }

    return polygons;
  }

  List<Polyline> _buildPolylines() {
    final polylines = <Polyline>[];

    void addGlowLine(List<LatLng>? points, Color color, double width) {
      if (points == null || points.length < 2) return;
      polylines
        ..add(Polyline(
          points: points,
          color: color.withValues(alpha: 0.4),
          strokeWidth: width * 2.2,
        ))
        ..add(Polyline(points: points, color: color, strokeWidth: width));
    }

    addGlowLine(widget.connectorRoutePoints, const Color(0xFFFF9100), 3.5);
    addGlowLine(widget.routePoints, AppTheme.neonCyan, 3.5);
    addGlowLine(widget.liveRunTrace, AppTheme.neonLime, 4.0);

    return polylines;
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];

    // Label each of the runner's own territories at its centre.
    for (final t in widget.territories ?? const <HomeMapTerritory>[]) {
      if (!t.isUserTerritory) continue;
      final center = Geo.centroid(_ring(t));
      if (center == null) continue;
      markers.add(
        Marker(
          point: center,
          width: 150,
          height: 30,
          child: IgnorePointer(
            child: _MapLabel(
              icon: Icons.workspace_premium,
              iconColor: AppTheme.gold,
              text: t.name,
              borderColor: AppTheme.fromHex(t.ownerColor),
            ),
          ),
        ),
      );
    }

    final connector = widget.connectorRoutePoints;
    if (connector != null &&
        connector.length >= 2 &&
        widget.distanceToTraceKm != null) {
      final meters = (widget.distanceToTraceKm! * 1000).round();
      markers.add(
        Marker(
          point: connector[connector.length ~/ 2],
          width: 120,
          height: 28,
          child: IgnorePointer(
            child: _MapLabel(
              icon: Icons.navigation,
              iconColor: const Color(0xFFFF9100),
              text: meters >= 1000
                  ? '${(meters / 1000).toStringAsFixed(1)} km away'
                  : '$meters m away',
              borderColor: const Color(0xFFFF9100),
            ),
          ),
        ),
      );
    }

    final route = widget.routePoints;
    if (route != null && route.isNotEmpty) {
      markers.add(
        Marker(
          point: route.first,
          width: 70,
          height: 26,
          child: const IgnorePointer(
            child: _MapLabel(
              icon: Icons.flag,
              iconColor: AppTheme.neonLime,
              text: 'START',
              borderColor: AppTheme.neonLime,
            ),
          ),
        ),
      );
    }

    if (widget.baseOrigin != null) {
      final color = widget.isLoopClosed ? AppTheme.neonLime : AppTheme.gold;
      markers.add(
        Marker(
          point: widget.baseOrigin!,
          width: 76,
          height: 52,
          alignment: Alignment.topCenter,
          child: IgnorePointer(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MapLabel(
                  icon: widget.isLoopClosed ? Icons.verified : Icons.home,
                  iconColor: color,
                  text: widget.isLoopClosed ? 'CLAIM' : 'BASE',
                  borderColor: color,
                ),
                Icon(Icons.location_on, color: color, size: 20),
              ],
            ),
          ),
        ),
      );
    }

    if (widget.showUserRadar && widget.userLocation != null) {
      markers.add(
        Marker(
          point: widget.userLocation!,
          width: 96,
          height: 96,
          // Rotate with the map: the beam is drawn relative to map north.
          rotate: false,
          child: IgnorePointer(
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (widget.showHeading)
                  ValueListenableBuilder<HeadingReading?>(
                    valueListenable: _headingValue,
                    builder: (_, heading, beam) => heading == null
                        ? const SizedBox.shrink()
                        : Transform.rotate(
                            key: const Key('user_heading_beam'),
                            angle: heading.degrees * math.pi / 180,
                            child: beam,
                          ),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: const Size(96, 96),
                        painter: _HeadingBeamPainter(widget.userColor),
                      ),
                    ),
                  ),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.userColor.withValues(alpha: 0.5),
                      width: 2,
                    ),
                    color: widget.userColor.withValues(alpha: 0.12),
                  ),
                ),
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: widget.userColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: widget.userColor.withValues(alpha: 0.8),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return markers;
  }

  Widget _buildTileLayer() {
    final mapboxToken = ApiConfig.mapboxAccessToken;
    if (mapboxToken.isNotEmpty) {
      return TileLayer(
        urlTemplate:
            'https://api.mapbox.com/styles/v1/mapbox/${_style.styleId}/tiles/256/{z}/{x}/{y}@2x?access_token=$mapboxToken',
        userAgentPackageName: 'com.runtoclaim.app',
        maxZoom: 19,
        minZoom: 3,
      );
    }

    // Fallback to OpenStreetMap if no Mapbox token is configured
    final tileLayer = TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.runtoclaim.app',
      maxZoom: 19,
      minZoom: 3,
    );

    if (!_darkMode) return tileLayer;

    // Dark inverter matrix giving fallback OSM tiles a dark mode look
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        -0.25, -0.25, -0.25, 0, 240, // R
        -0.25, -0.25, -0.25, 0, 240, // G
        -0.25, -0.25, -0.25, 0, 240, // B
        0, 0, 0, 1, 0, // Alpha
      ]),
      child: tileLayer,
    );
  }

  void _cycleMapStyle() {
    setState(() {
      const values = MapboxMapStyle.values;
      _style = values[(values.indexOf(_style) + 1) % values.length];
    });
  }

  void _recenter() {
    _userMovedCamera = false;
    if (widget.autoFitBounds && !widget.followUser) {
      _fitBounds();
    } else {
      _safeMove(
          widget.userLocation ?? widget.initialCenter, widget.initialZoom);
    }
  }

  void _zoomBy(double delta) {
    _userMovedCamera = true;
    final cam = _mapController.camera;
    _safeMove(cam.center, (cam.zoom + delta).clamp(4.0, 18.0));
  }

  void _onTerritoryHit() {
    final hit = _hitNotifier.value;
    if (hit == null || widget.onTerritoryTapped == null) return;
    if (hit.hitValues.isNotEmpty) {
      widget.onTerritoryTapped!(hit.hitValues.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final territorySig = [
      identityHashCode(w.territories),
      w.territories?.length
    ];

    final polygonSig = [
      ...territorySig,
      w.highlightTerritoryId,
      _listSig(w.highlightPolygon),
      w.highlightColor,
      _listSig(w.baseTerritoryPolygon),
      w.isLoopClosed,
      w.userColor,
      w.onTerritoryTapped != null,
    ];
    if (!listEquals(polygonSig, _polygonSig)) {
      _polygonSig = polygonSig;
      final layer = PolygonLayer<int>(
        polygons: _buildTerritoryPolygons(),
        hitNotifier: w.onTerritoryTapped != null ? _hitNotifier : null,
      );
      _polygonLayer = w.onTerritoryTapped != null
          ? GestureDetector(onTap: _onTerritoryHit, child: layer)
          : layer;
    }

    final polylineSig = [
      _listSig(w.connectorRoutePoints),
      _listSig(w.routePoints),
      _listSig(w.liveRunTrace),
    ];
    if (!listEquals(polylineSig, _polylineSig)) {
      _polylineSig = polylineSig;
      _polylineLayer = PolylineLayer(polylines: _buildPolylines());
    }

    final markerSig = [
      ...territorySig,
      _listSig(w.connectorRoutePoints),
      w.distanceToTraceKm,
      _listSig(w.routePoints),
      w.baseOrigin,
      w.isLoopClosed,
      w.showUserRadar,
      w.userLocation,
      w.userColor,
      w.showHeading,
    ];
    if (!listEquals(markerSig, _markerSig)) {
      _markerSig = markerSig;
      // Labels stay upright when the map turns in heading-up mode.
      _markerLayer = MarkerLayer(markers: _buildMarkers(), rotate: true);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.userLocation ?? widget.initialCenter,
              initialZoom: widget.initialZoom,
              minZoom: 4.0,
              maxZoom: 18.0,
              onMapReady: _onMapReady,
              onPositionChanged: (_, hasGesture) {
                if (hasGesture) _userMovedCamera = true;
                _scheduleViewportReport();
              },
              interactionOptions: InteractionOptions(
                flags: widget.isInteractive
                    ? InteractiveFlag.all & ~InteractiveFlag.rotate
                    : InteractiveFlag.none,
              ),
            ),
            children: [
              _buildTileLayer(),
              _polygonLayer!,
              _polylineLayer!,
              _markerLayer!,
            ],
          ),
        ),

        if (widget.isInteractive && widget.showControls)
          Positioned(
            right: 14,
            top: widget.controlsTop,
            child: Column(
              children: [
                if (widget.showHeading && _heading != null) ...[
                  _buildMapButton(
                    key: const Key('heading_mode_button'),
                    icon: _followHeading
                        ? Icons.navigation
                        : Icons.explore_outlined,
                    tooltip: _followHeading
                        ? 'Back to north-up'
                        : 'Face my direction',
                    color: _followHeading ? AppTheme.neonLime : Colors.white,
                    onPressed: _toggleHeadingMode,
                  ),
                  const SizedBox(height: 8),
                ],
                _buildMapButton(
                  icon: _style.icon,
                  tooltip: 'Map style: ${_style.displayName}',
                  color: _style == MapboxMapStyle.dark
                      ? AppTheme.cyan
                      : (_style == MapboxMapStyle.satellite
                          ? Colors.tealAccent
                          : Colors.orangeAccent),
                  onPressed: _cycleMapStyle,
                ),
                const SizedBox(height: 8),
                _buildMapButton(
                  key: const Key('recenter_gps_fab'),
                  icon: Icons.my_location,
                  tooltip: 'Recenter',
                  color: AppTheme.cyan,
                  onPressed: _recenter,
                ),
                const SizedBox(height: 8),
                _buildMapButton(
                  icon: Icons.add,
                  tooltip: 'Zoom in',
                  color: Colors.white,
                  onPressed: () => _zoomBy(1),
                ),
                const SizedBox(height: 8),
                _buildMapButton(
                  icon: Icons.remove,
                  tooltip: 'Zoom out',
                  color: Colors.white,
                  onPressed: () => _zoomBy(-1),
                ),
              ],
            ),
          ),

        if (widget.showHeading && (_heading?.needsCalibration ?? false))
          Positioned(
            left: 10,
            bottom: 28,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: AppTheme.gold.withValues(alpha: 0.7)),
                ),
                child: const Text(
                  'Compass interference — move the phone in a figure 8',
                  style: TextStyle(color: AppTheme.gold, fontSize: 10),
                ),
              ),
            ),
          ),

        // Attribution (required by Mapbox & OSM terms)
        Positioned(
          left: 10,
          bottom: 6,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                ApiConfig.mapboxAccessToken.isNotEmpty
                    ? '© Mapbox © OpenStreetMap'
                    : '© OpenStreetMap contributors',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMapButton({
    Key? key,
    required IconData icon,
    required String tooltip,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        key: key,
        color: AppTheme.darkSurface.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: color, size: 19),
          ),
        ),
      ),
    );
  }
}

/// A soft cone pointing up (north before rotation), like a navigation beam.
class _HeadingBeamPainter extends CustomPainter {
  _HeadingBeamPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    const spread = 32 * math.pi / 180;
    final path = ui.Path()
      ..moveTo(c.dx, c.dy)
      ..arcTo(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2 - spread,
        spread * 2,
        false,
      )
      ..close();
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_HeadingBeamPainter old) => old.color != color;
}

class _MapLabel extends StatelessWidget {
  const _MapLabel({
    required this.icon,
    required this.iconColor,
    required this.text,
    required this.borderColor,
  });

  final IconData icon;
  final Color iconColor;
  final String text;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: AppTheme.darkSurface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 12),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
