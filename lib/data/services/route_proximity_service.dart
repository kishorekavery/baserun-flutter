import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:proximity_sensor/proximity_sensor.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/home_map_territory.dart';

/// A nearby territory the runner can head to, with its perimeter as the route.
class IdentifiedRoute {
  final String id;
  final int? territoryId;
  final String name;
  final String territoryName;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final double targetDistanceKm;
  final String colorHex;
  final List<LatLng> pathPoints;
  final List<LatLng> connectorPath;

  const IdentifiedRoute({
    required this.id,
    this.territoryId,
    required this.name,
    required this.territoryName,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.targetDistanceKm,
    required this.colorHex,
    required this.pathPoints,
    this.connectorPath = const [],
  });

  IdentifiedRoute copyWith({
    String? id,
    int? territoryId,
    String? name,
    String? territoryName,
    double? latitude,
    double? longitude,
    double? distanceKm,
    double? targetDistanceKm,
    String? colorHex,
    List<LatLng>? pathPoints,
    List<LatLng>? connectorPath,
  }) {
    return IdentifiedRoute(
      id: id ?? this.id,
      territoryId: territoryId ?? this.territoryId,
      name: name ?? this.name,
      territoryName: territoryName ?? this.territoryName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      distanceKm: distanceKm ?? this.distanceKm,
      targetDistanceKm: targetDistanceKm ?? this.targetDistanceKm,
      colorHex: colorHex ?? this.colorHex,
      pathPoints: pathPoints ?? this.pathPoints,
      connectorPath: connectorPath ?? this.connectorPath,
    );
  }
}

/// Proximity-sensor (pocket detection) and nearby-route helpers.
class RouteProximityService {
  static final RouteProximityService _instance =
      RouteProximityService._internal();

  factory RouteProximityService({
    Stream<int>? mockSensorEvents,
  }) {
    if (mockSensorEvents != null) {
      _instance._mockSensorEvents = mockSensorEvents;
    }
    return _instance;
  }

  RouteProximityService._internal();

  /// Territories further than this are not suggested as a route.
  static const double maxSuggestionDistanceKm = 5.0;

  /// Reused for Mapbox Directions so repeat lookups keep the connection.
  final http.Client _directionsClient = http.Client();

  Stream<int>? _mockSensorEvents;
  StreamSubscription<int>? _proximitySubscription;
  bool _isNear = false;
  bool get isNear => _isNear;

  final StreamController<bool> _proximityStateController =
      StreamController<bool>.broadcast();
  Stream<bool> get proximityStateStream => _proximityStateController.stream;

  IdentifiedRoute? _currentIdentifiedRoute;
  IdentifiedRoute? get currentIdentifiedRoute => _currentIdentifiedRoute;

  /// Listens to the hardware proximity sensor; emits `true` when the phone is
  /// covered (e.g. in a pocket) so the run screen can lock its controls.
  void startProximityMonitoring() {
    try {
      _proximitySubscription?.cancel();
      final stream = _mockSensorEvents ?? ProximitySensor.events;
      _proximitySubscription = stream.listen(
        (int event) {
          final isNearNow = event > 0;
          if (isNearNow != _isNear) {
            _isNear = isNearNow;
            _proximityStateController.add(isNearNow);
          }
        },
        onError: (err) {
          debugPrint('RouteProximityService: Sensor error: $err');
        },
      );
    } catch (e) {
      debugPrint('RouteProximityService: Proximity sensor not available: $e');
    }
  }

  void stopProximityMonitoring() {
    _proximitySubscription?.cancel();
    _proximitySubscription = null;
  }

  /// Straight-line fallback connector from the runner to the closest point of
  /// the route, used until (or if) walking directions are available.
  List<LatLng> calculateRouteToTrace({
    required double userLat,
    required double userLng,
    required IdentifiedRoute route,
  }) {
    final start = LatLng(userLat, userLng);
    if (route.pathPoints.isEmpty) return [start];
    final entry = _closestPoint(start, route.pathPoints);
    return [start, entry];
  }

  static LatLng _closestPoint(LatLng from, List<LatLng> points) {
    var best = points.first;
    var bestD = double.infinity;
    for (final p in points) {
      final d = Geo.metersBetween(from, p);
      if (d < bestD) {
        bestD = d;
        best = p;
      }
    }
    return best;
  }

  /// Fetches pedestrian directions from the Mapbox Directions API.
  /// Returns [] when unavailable so callers keep the straight-line fallback.
  Future<List<LatLng>> fetchMapboxWalkingRoute({
    required double startLat,
    required double startLng,
    required LatLng targetPoint,
    http.Client? client,
  }) async {
    final token = ApiConfig.mapboxAccessToken;
    if (token.isEmpty) return [];

    try {
      final url = Uri.parse(
        'https://api.mapbox.com/directions/v5/mapbox/walking/'
        '$startLng,$startLat;${targetPoint.longitude},${targetPoint.latitude}'
        '?geometries=geojson&overview=full&access_token=$token',
      );
      final response = await (client ?? _directionsClient)
          .get(url)
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final routes = data['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          final geometry = routes[0]['geometry'] as Map<String, dynamic>?;
          final coords = geometry?['coordinates'] as List?;
          if (coords != null && coords.isNotEmpty) {
            return coords.map((c) {
              final pair = c as List;
              return LatLng(
                  (pair[1] as num).toDouble(), (pair[0] as num).toDouble());
            }).toList();
          }
        }
      }
    } catch (e) {
      debugPrint('RouteProximityService: directions failed: $e');
    }
    return [];
  }

  /// Picks the closest territory (by nearest boundary vertex) within
  /// [maxDistanceKm] and returns its perimeter as a suggested route, or null
  /// when nothing is close enough.
  IdentifiedRoute? identifyNearestRoute(
    double userLat,
    double userLng, {
    List<HomeMapTerritory>? territories,
    double maxDistanceKm = maxSuggestionDistanceKm,
    bool Function(HomeMapTerritory)? where,
  }) {
    final user = LatLng(userLat, userLng);
    IdentifiedRoute? nearest;
    var minDistance = double.infinity;

    for (final t in territories ?? const <HomeMapTerritory>[]) {
      if (where != null && !where(t)) continue;
      final ring = Geo.parseWkt(t.polygonWkt);
      if (ring.length < 3) continue;
      final entry = _closestPoint(user, ring);
      final distKm = Geo.metersBetween(user, entry) / 1000.0;
      if (distKm < minDistance) {
        minDistance = distKm;
        final perimeterKm = Geo.pathLengthKm([...ring, ring.first]);
        nearest = IdentifiedRoute(
          id: 'terr_${t.id}',
          territoryId: t.id,
          name: t.name,
          territoryName: t.name,
          latitude: entry.latitude,
          longitude: entry.longitude,
          distanceKm: distKm,
          targetDistanceKm: perimeterKm,
          colorHex: t.ownerColor,
          pathPoints: ring,
        );
      }
    }

    if (nearest == null || minDistance > maxDistanceKm) {
      _currentIdentifiedRoute = null;
      return null;
    }

    nearest = nearest.copyWith(
      connectorPath: calculateRouteToTrace(
        userLat: userLat,
        userLng: userLng,
        route: nearest,
      ),
    );
    _currentIdentifiedRoute = nearest;
    return nearest;
  }

  void setMockSensorStream(Stream<int> stream) {
    _mockSensorEvents = stream;
  }

  void reset() {
    stopProximityMonitoring();
    _isNear = false;
    _currentIdentifiedRoute = null;
    _mockSensorEvents = null;
  }
}
