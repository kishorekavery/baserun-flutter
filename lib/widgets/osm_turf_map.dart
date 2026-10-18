import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../app_theme.dart';
import '../models/app_models.dart';

class OsmTurfMap extends StatefulWidget {
  const OsmTurfMap({
    super.key,
    this.initialCenter = const LatLng(13.0827, 80.2830),
    this.initialZoom = 14.0,
    this.showRoute = false,
    this.routeProgress = 1.0,
    this.highlightTerritoryId,
    this.showUserRadar = true,
    this.userColor = const Color(0xFF00E5FF),
    this.territories,
    this.isInteractive = true,
    this.isDarkMode = true,
    this.onTerritoryTapped,
  });

  final LatLng initialCenter;
  final double initialZoom;
  final bool showRoute;
  final double routeProgress;
  final int? highlightTerritoryId;
  final bool showUserRadar;
  final Color userColor;
  final List<HomeMapTerritoryModel>? territories;
  final bool isInteractive;
  final bool isDarkMode;
  final ValueChanged<int>? onTerritoryTapped;

  @override
  State<OsmTurfMap> createState() => _OsmTurfMapState();
}

class _OsmTurfMapState extends State<OsmTurfMap> {
  late final MapController _mapController;
  late bool _darkMode;

  // Running Route Points (Marina Beach Loop)
  static const List<LatLng> _routePoints = [
    LatLng(13.0827, 80.2820),
    LatLng(13.0860, 80.2835),
    LatLng(13.0900, 80.2850),
    LatLng(13.0940, 80.2865),
    LatLng(13.0935, 80.2905),
    LatLng(13.0880, 80.2885),
    LatLng(13.0840, 80.2860),
    LatLng(13.0827, 80.2820),
  ];

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _darkMode = widget.isDarkMode;
  }

  Color _parseHex(String hex, {Color fallback = const Color(0xFF00E5FF)}) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  List<LatLng> _parseWkt(String wkt) {
    try {
      final clean = wkt
          .replaceAll('POLYGON', '')
          .replaceAll('(', '')
          .replaceAll(')', '')
          .trim();
      if (clean.isEmpty) return [];
      final pairs = clean.split(',');
      final points = <LatLng>[];
      for (final pair in pairs) {
        final parts = pair.trim().split(RegExp(r'\s+'));
        if (parts.length >= 2) {
          final lng = double.parse(parts[0]);
          final lat = double.parse(parts[1]);
          points.add(LatLng(lat, lng));
        }
      }
      return points;
    } catch (_) {
      return [];
    }
  }

  // Pre-configured territories around Chennai
  List<Polygon> _buildTerritoryPolygons() {
    final polygons = <Polygon>[];

    // Default territories if none passed from API
    final defaultZones = [
      // 1. Marina Beach (North) - Your Territory
      _Zone(
        id: 1,
        name: 'Marina Beach (North)',
        color: widget.userColor,
        points: const [
          LatLng(13.0780, 80.2810),
          LatLng(13.0930, 80.2850),
          LatLng(13.0950, 80.2940),
          LatLng(13.0800, 80.2900),
        ],
      ),
      // 2. Chennai Runners - Central Territory
      _Zone(
        id: 2,
        name: 'Chennai Runners',
        color: const Color(0xFFE91E63),
        points: const [
          LatLng(13.0600, 80.2520),
          LatLng(13.0750, 80.2560),
          LatLng(13.0720, 80.2750),
          LatLng(13.0580, 80.2700),
        ],
      ),
      // 3. Marina Striders - Foreshore Coast
      _Zone(
        id: 3,
        name: 'Marina Striders',
        color: const Color(0xFF00B0FF),
        points: const [
          LatLng(13.0300, 80.2760),
          LatLng(13.0500, 80.2790),
          LatLng(13.0480, 80.2890),
          LatLng(13.0280, 80.2860),
        ],
      ),
      // 4. Anna Nagar Central
      _Zone(
        id: 4,
        name: 'Anna Nagar Central',
        color: const Color(0xFFFF9100),
        points: const [
          LatLng(13.0800, 80.2080),
          LatLng(13.0960, 80.2120),
          LatLng(13.0930, 80.2280),
          LatLng(13.0770, 80.2240),
        ],
      ),
      // 5. Beach Crew - Besant Nagar
      _Zone(
        id: 5,
        name: 'Beach Crew',
        color: const Color(0xFF76FF03),
        points: const [
          LatLng(12.9950, 80.2660),
          LatLng(13.0150, 80.2690),
          LatLng(13.0130, 80.2780),
          LatLng(12.9930, 80.2750),
        ],
      ),
    ];

    if (widget.territories != null && widget.territories!.isNotEmpty) {
      for (final t in widget.territories!) {
        var pts = _parseWkt(t.polygonWkt);
        if (pts.isEmpty) {
          final matched = defaultZones.firstWhere(
            (dz) => dz.id == t.id,
            orElse: () => defaultZones.first,
          );
          pts = matched.points;
        }
        final color = _parseHex(t.ownerColor);
        final isSelected = widget.highlightTerritoryId == t.id;

        polygons.add(
          Polygon(
            points: pts,
            color: color.withValues(alpha: isSelected ? 0.40 : 0.22),
            borderColor: color,
            borderStrokeWidth: isSelected ? 3.0 : 1.8,
          ),
        );
      }
    } else {
      for (final z in defaultZones) {
        final isSelected = widget.highlightTerritoryId == z.id;
        polygons.add(
          Polygon(
            points: z.points,
            color: z.color.withValues(alpha: isSelected ? 0.40 : 0.22),
            borderColor: z.color,
            borderStrokeWidth: isSelected ? 3.0 : 1.8,
          ),
        );
      }
    }

    return polygons;
  }

  // Running Route Polyline
  List<Polyline> _buildPolylines() {
    if (!widget.showRoute) return [];

    final count = (_routePoints.length * widget.routeProgress.clamp(0.1, 1.0)).toInt();
    final active = _routePoints.take(count.clamp(2, _routePoints.length)).toList();

    return [
      // Glow underlayer
      Polyline(
        points: active,
        color: const Color(0xFF00E5FF).withValues(alpha: 0.4),
        strokeWidth: 8.0,
      ),
      // Sharp core line
      Polyline(
        points: active,
        color: const Color(0xFF00E5FF),
        strokeWidth: 3.5,
      ),
    ];
  }

  // Markers (User location, Territory crowns, Start point)
  List<Marker> _buildMarkers() {
    final markers = <Marker>[];

    // Territory Crown & Label Markers
    markers.add(
      Marker(
        point: const LatLng(13.0860, 80.2870),
        width: 160,
        height: 38,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF101828).withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: widget.userColor, width: 1.2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.workspace_premium, color: Color(0xFFFFD700), size: 16),
              SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Marina Beach (You)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // Route Start Marker
    if (widget.showRoute) {
      markers.add(
        Marker(
          point: _routePoints.first,
          width: 20,
          height: 20,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF76FF03),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black, width: 2),
            ),
          ),
        ),
      );

      // Active runner head point
      final count = (_routePoints.length * widget.routeProgress.clamp(0.1, 1.0)).toInt();
      final active = _routePoints.take(count.clamp(2, _routePoints.length)).toList();
      final head = active.last;

      markers.add(
        Marker(
          point: head,
          width: 32,
          height: 32,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 14,
                height: 14,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // User Radar Marker
    if (widget.showUserRadar && !widget.showRoute) {
      markers.add(
        Marker(
          point: widget.initialCenter,
          width: 60,
          height: 60,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer radar ring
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
              // Inner glowing core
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
      );
    }

    return markers;
  }

  // Dark Cyberpunk Color Matrix for OpenStreetMap tiles
  Widget _buildTileLayer() {
    final tileLayer = TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.runtoclaim.app',
      maxZoom: 19,
      minZoom: 3,
    );

    if (!_darkMode) {
      return tileLayer;
    }

    // High-contrast dark inverter matrix giving OSM tiles a sleek dark mode look
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        -0.25, -0.25, -0.25, 0, 240, // R
        -0.25, -0.25, -0.25, 0, 240, // G
        -0.25, -0.25, -0.25, 0, 240, // B
        0,     0,     0,     1, 0,   // Alpha
      ]),
      child: tileLayer,
    );
  }

  void _recenter() {
    _mapController.move(widget.initialCenter, widget.initialZoom);
  }

  void _zoomIn() {
    _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1);
  }

  void _zoomOut() {
    _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // OpenStreetMap Tile Map + Turf Polygon Layers
        Positioned.fill(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.initialCenter,
              initialZoom: widget.initialZoom,
              minZoom: 4.0,
              maxZoom: 18.0,
              interactionOptions: InteractionOptions(
                flags: widget.isInteractive
                    ? InteractiveFlag.all
                    : InteractiveFlag.none,
              ),
            ),
            children: [
              _buildTileLayer(),
              PolygonLayer(polygons: _buildTerritoryPolygons()),
              PolylineLayer(polylines: _buildPolylines()),
              MarkerLayer(markers: _buildMarkers()),
            ],
          ),
        ),

        // Map Control Bar (Recenter, Dark/Daylight Toggle, Zoom)
        if (widget.isInteractive)
          Positioned(
            right: 14,
            top: 70,
            child: Column(
              children: [
                _buildMapButton(
                  icon: _darkMode ? Icons.dark_mode : Icons.light_mode,
                  tooltip: _darkMode ? 'Switch to Light Map' : 'Switch to Dark Map',
                  color: _darkMode ? AppTheme.cyan : Colors.orangeAccent,
                  onPressed: () => setState(() => _darkMode = !_darkMode),
                ),
                const SizedBox(height: 8),
                _buildMapButton(
                  icon: Icons.my_location,
                  tooltip: 'Recenter on You',
                  color: AppTheme.cyan,
                  onPressed: _recenter,
                ),
                const SizedBox(height: 8),
                _buildMapButton(
                  icon: Icons.add,
                  tooltip: 'Zoom In',
                  color: Colors.white,
                  onPressed: _zoomIn,
                ),
                const SizedBox(height: 8),
                _buildMapButton(
                  icon: Icons.remove,
                  tooltip: 'Zoom Out',
                  color: Colors.white,
                  onPressed: _zoomOut,
                ),
              ],
            ),
          ),

        // OSM Attribution watermark badge (Required by OSM tile policy)
        Positioned(
          left: 10,
          bottom: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              '© OpenStreetMap contributors',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 9,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMapButton({
    required IconData icon,
    required String tooltip,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFF101828).withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 6,
              ),
            ],
          ),
          child: Icon(icon, color: color, size: 19),
        ),
      ),
    );
  }
}

class _Zone {
  final int id;
  final String name;
  final Color color;
  final List<LatLng> points;

  const _Zone({
    required this.id,
    required this.name,
    required this.color,
    required this.points,
  });
}
