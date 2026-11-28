import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Geometry helpers shared by the map, run tracking and claim flows.
class Geo {
  Geo._();

  // roundResult would snap every GPS step to whole meters and skew distance.
  static const Distance _distance = Distance(roundResult: false);

  /// First coordinate ring of a WKT geometry.
  static final RegExp _wktRing = RegExp(r'\(\s*([-\d.eE+\s,]+?)\s*\)');
  static final RegExp _whitespace = RegExp(r'\s+');

  /// Great-circle distance between two points in meters.
  static double metersBetween(LatLng a, LatLng b) =>
      _distance.as(LengthUnit.Meter, a, b);

  /// Total length of a path in kilometers.
  static double pathLengthKm(List<LatLng> points) {
    if (points.length < 2) return 0;
    var meters = 0.0;
    for (var i = 1; i < points.length; i++) {
      meters += metersBetween(points[i - 1], points[i]);
    }
    return meters / 1000.0;
  }

  /// Area enclosed by a path (treated as a closed ring) in km², using a local
  /// equirectangular projection. Accurate enough for run-sized loops.
  static double polygonAreaKm2(List<LatLng> points) {
    if (points.length < 3) return 0;
    final refLat = points.first.latitude;
    final refLng = points.first.longitude;
    const metersPerDegreeLat = 111132.92;
    final metersPerDegreeLng = 111412.84 * math.cos(refLat * math.pi / 180.0);

    var area = 0.0;
    for (var i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      final xi = (points[i].longitude - refLng) * metersPerDegreeLng;
      final yi = (points[i].latitude - refLat) * metersPerDegreeLat;
      final xj = (points[j].longitude - refLng) * metersPerDegreeLng;
      final yj = (points[j].latitude - refLat) * metersPerDegreeLat;
      area += (xi * yj) - (xj * yi);
    }
    return (area.abs() / 2.0) / 1000000.0;
  }

  /// Parses a WKT `POLYGON` (or the outer ring of the first `MULTIPOLYGON`
  /// member) into points. WKT is `lng lat`; returns [] on malformed input.
  static List<LatLng> parseWkt(String? wkt) {
    if (wkt == null || wkt.trim().isEmpty) return const [];
    final match = _wktRing.firstMatch(wkt);
    if (match == null) return const [];
    final points = <LatLng>[];
    for (final pair in match.group(1)!.split(',')) {
      final parts = pair.trim().split(_whitespace);
      // A ring with any unreadable vertex is unusable as a whole.
      if (parts.length < 2) return const [];
      final lng = double.tryParse(parts[0]);
      final lat = double.tryParse(parts[1]);
      if (lat == null || lng == null) return const [];
      points.add(LatLng(lat, lng));
    }
    return points;
  }

  /// Serializes points to a closed WKT `POLYGON`.
  static String toWkt(List<LatLng> points) {
    if (points.length < 3) return '';
    final ring = List<LatLng>.from(points);
    if (ring.first != ring.last) ring.add(ring.first);
    final coords = ring.map((p) => '${p.longitude} ${p.latitude}').join(', ');
    return 'POLYGON (($coords))';
  }

  /// Centroid of a set of points (simple average; fine for small polygons).
  static LatLng? centroid(List<LatLng> points) {
    if (points.isEmpty) return null;
    var lat = 0.0, lng = 0.0;
    for (final p in points) {
      lat += p.latitude;
      lng += p.longitude;
    }
    return LatLng(lat / points.length, lng / points.length);
  }
}

/// Display formatting for run metrics.
class RunFormat {
  RunFormat._();

  static String duration(int totalSeconds) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  /// Pace in min/km, e.g. `6'12"`. Returns `--'--"` when not meaningful.
  static String pace(int seconds, double km) {
    if (km < 0.01 || seconds <= 0) return "--'--\"";
    final paceSeconds = (seconds / km).round();
    if (paceSeconds >= 60 * 60) return "--'--\"";
    final m = paceSeconds ~/ 60;
    final s = paceSeconds % 60;
    return "$m'${s.toString().padLeft(2, '0')}\"";
  }

  static String km(double km) =>
      km >= 100 ? km.toStringAsFixed(0) : km.toStringAsFixed(km >= 10 ? 1 : 2);

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// `2026-10-24T01:35:10Z` → `Oct 24, 2026` (local time). Non-ISO input is
  /// returned unchanged, since older backends send preformatted dates.
  static String date(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    final d = parsed.toLocal();
    return '${_months[d.month - 1]} ${d.day}, ${d.year}';
  }

  /// Compact age like social feeds: `now`, `5m`, `3h`, `2d`, else a date.
  static String timeAgo(String value, {DateTime? now}) {
    final t = DateTime.tryParse(value);
    if (t == null) return value;
    final diff = (now ?? DateTime.now()).difference(t.toLocal());
    if (diff.inSeconds < 60) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return date(value);
  }

  static String area(double km2) {
    if (km2 <= 0) return '0 m²';
    if (km2 < 0.01) return '${(km2 * 1000000).round()} m²';
    return '${km2.toStringAsFixed(2)} km²';
  }
}
