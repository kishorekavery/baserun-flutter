import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/start_run_request.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/route_proximity_service.dart';
import 'package:run_to_claim/data/services/runs_service.dart';
import 'package:run_to_claim/features/run/run_models.dart';

/// Starts a run session and opens the run screen: location permission →
/// GPS fix → `POST /runs/start` → `/run-in-progress`.
class RunLauncher {
  RunLauncher({RunsService? runs, DeviceLocationService? location})
      : _runs = runs ?? RunsService(),
        _location = location ?? DeviceLocationService();

  final RunsService _runs;
  final DeviceLocationService _location;

  /// Starts a run and waits until the run flow is closed. Returns false when
  /// it couldn't start (permission denied, server error).
  ///
  /// [targetTerritoryId] marks a challenge or fortify run on that territory;
  /// its perimeter is passed as [route] so the runner can follow it.
  Future<bool> launch(
    BuildContext context, {
    IdentifiedRoute? route,
    int? targetTerritoryId,
    String? title,
    String? targetPace,
  }) async {
    final access = await _location.requestLocationAccessAndGetCurrentPosition(
      timeout: const Duration(seconds: 8),
    );
    if (!context.mounted) return false;
    if (!access.granted) {
      _showLocationRequired(context, access.permission, access.serviceEnabled);
      return false;
    }

    final pos = access.position ?? _location.currentPosition;
    final start = pos != null ? LatLng(pos.latitude, pos.longitude) : null;
    final runTitle =
        title ?? (route != null ? '${route.name} Loop' : 'Base Run');
    final request = StartRunRequest(
      title: runTitle,
      targetTerritoryId: targetTerritoryId,
      routeMode: targetTerritoryId == null ? 'free_run' : null,
      startLatitude: start?.latitude,
      startLongitude: start?.longitude,
      deviceInfo: deviceInfo(),
    );

    String activityId;
    String resolvedTitle = runTitle;
    try {
      final res = await _runs.startRun(request);
      activityId = res.activityId;
      if (res.title.isNotEmpty) resolvedTitle = res.title;
    } on ApiException catch (e) {
      if (!e.isNetworkError) {
        if (context.mounted) {
          showAppSnackBar(context, 'Couldn\'t start your run. ${e.userMessage}',
              isError: true);
        }
        return false;
      }
      // Offline: the server creates unknown activity ids on the first
      // telemetry batch or on finish, so the run still counts.
      activityId = newOfflineActivityId();
      if (context.mounted) {
        showAppSnackBar(
          context,
          'You\'re offline. Recording anyway — the run syncs when you reconnect.',
        );
      }
    }

    if (!context.mounted) return false;
    await Navigator.pushNamed(
      context,
      '/run-in-progress',
      arguments: RunStartArgs(
        activityId: activityId,
        title: resolvedTitle,
        startLocation: start,
        routePoints: route?.pathPoints,
        connectorRoute: route?.connectorPath,
        targetTerritoryId: targetTerritoryId,
        targetPace: targetPace,
      ),
    );
    return true;
  }

  /// `act_` + 24 hex chars, the format the backend uses.
  @visibleForTesting
  static String newOfflineActivityId([math.Random? random]) {
    final r = random ?? math.Random.secure();
    final hex =
        List.generate(24, (_) => r.nextInt(16).toRadixString(16)).join();
    return 'act_$hex';
  }

  static String deviceInfo() {
    final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    return 'BASER app ($platform)';
  }

  void _showLocationRequired(
    BuildContext context,
    LocationPermission permission,
    bool serviceEnabled,
  ) {
    final forever = permission == LocationPermission.deniedForever;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(serviceEnabled ? 'Location needed' : 'Turn on location'),
        content: Text(
          serviceEnabled
              ? 'BASER needs your location to record your run and the territory you claim.'
              : 'Location services are off. Turn on GPS to record your run.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Not now'),
          ),
          if (forever || !serviceEnabled)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                serviceEnabled
                    ? _location.openAppSettings()
                    : _location.openLocationSettings();
              },
              child: const Text('Open settings'),
            ),
        ],
      ),
    );
  }
}
