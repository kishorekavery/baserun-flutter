import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/data/models/gps_point.dart';
import 'package:run_to_claim/data/models/run_summary_response.dart';
import 'package:run_to_claim/data/models/territory_claimed_response.dart';

/// Arguments for `/run-in-progress`.
class RunStartArgs {
  const RunStartArgs({
    required this.activityId,
    required this.title,
    this.startLocation,
    this.routePoints,
    this.connectorRoute,
    this.targetTerritoryId,
    this.targetPace,
  });

  final String activityId;
  final String title;
  final LatLng? startLocation;
  final List<LatLng>? routePoints;
  final List<LatLng>? connectorRoute;

  /// Set for challenge/fortify runs on an existing territory.
  final int? targetTerritoryId;

  /// Record pace to beat on a challenge run, e.g. `5'45"`.
  final String? targetPace;
}

/// A finished run: the backend summary plus the locally recorded path,
/// handed from the run screen to the summary/claim screens.
class CompletedRun {
  const CompletedRun({
    required this.summary,
    required this.points,
    required this.isClosedLoop,
    required this.localDistanceKm,
    required this.activeSeconds,
    this.startLocation,
  });

  final RunSummaryResponse summary;
  final List<GpsPoint> points;
  final bool isClosedLoop;
  final double localDistanceKm;
  final int activeSeconds;
  final LatLng? startLocation;

  List<LatLng> get path =>
      points.map((p) => LatLng(p.latitude, p.longitude)).toList();

  /// The server's verdict when it reports one, else local detection.
  bool get loopClosed => summary.isLoopClosed ?? isClosedLoop;

  /// Prefer the polygon the backend derived; fall back to the recorded loop.
  List<LatLng> get territoryPolygon {
    final fromServer = Geo.parseWkt(summary.polygonWkt);
    if (fromServer.length >= 3) return fromServer;
    return loopClosed ? path : const [];
  }

  double get areaKm2 =>
      summary.suggestedAreaKm2 ?? Geo.polygonAreaKm2(territoryPolygon);

  double get distanceKm =>
      summary.distanceKm > 0 ? summary.distanceKm : localDistanceKm;

  /// Duration/pace are computed by the server (wall clock minus pauses);
  /// fall back to the on-device clock for older backends or offline runs.
  String get durationLabel => summary.durationFormatted.isNotEmpty
      ? summary.durationFormatted
      : RunFormat.duration(summary.durationSeconds ?? activeSeconds);

  String get paceLabel => summary.paceFormatted.isNotEmpty
      ? summary.paceFormatted
      : RunFormat.pace(summary.durationSeconds ?? activeSeconds, distanceKm);

  /// Claimable once per run, only for a closed loop with real area.
  bool get canClaim =>
      summary.canClaimTerritory &&
      !summary.isClaimed &&
      loopClosed &&
      territoryPolygon.length >= 3;
}

/// Arguments for `/territory-claimed`.
class ClaimResult {
  const ClaimResult({required this.claimed, this.fallbackPolygon = const []});

  final TerritoryClaimedResponse claimed;
  final List<LatLng> fallbackPolygon;

  List<LatLng> get polygon {
    final fromServer = Geo.parseWkt(claimed.polygonWkt);
    return fromServer.length >= 3 ? fromServer : fallbackPolygon;
  }
}
