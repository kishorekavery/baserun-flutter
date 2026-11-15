import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';

/// Result of requesting location permission and reading current position
class LocationPermissionResult {
  final bool granted;
  final bool serviceEnabled;
  final LocationPermission permission;
  final Position? position;
  final String? errorMessage;

  const LocationPermissionResult({
    required this.granted,
    required this.serviceEnabled,
    required this.permission,
    this.position,
    this.errorMessage,
  });
}

/// Device Location Service managing permissions, current GPS location,
/// and location telemetry streams from the mobile device.
class DeviceLocationService {
  static final DeviceLocationService _instance =
      DeviceLocationService._internal();

  factory DeviceLocationService({
    GeolocatorPlatform? platform,
    FlutterSecureStorage? storage,
  }) {
    if (platform != null) {
      _instance._platform = platform;
    }
    if (storage != null) {
      _instance._storage = storage;
    }
    return _instance;
  }

  DeviceLocationService._internal();

  GeolocatorPlatform? _platform;
  GeolocatorPlatform get _geo => _platform ?? GeolocatorPlatform.instance;

  FlutterSecureStorage _storage = const FlutterSecureStorage();
  static bool _inMemoryEnabledOnce = false;
  static const String _locationEnabledKey = 'location_enabled_once';
  static const String _lastLatitudeKey = 'last_known_latitude';
  static const String _lastLongitudeKey = 'last_known_longitude';

  Position? _currentPosition;
  Position? get currentPosition => _currentPosition;

  StreamSubscription<Position>? _positionSubscription;
  final StreamController<Position> _positionController =
      StreamController<Position>.broadcast();
  Stream<Position> get positionStream => _positionController.stream;

  /// Default fallback location (Marina Beach, Chennai)
  static const double defaultLatitude = 13.0827;
  static const double defaultLongitude = 80.2707;

  /// Check if location permission is currently granted
  Future<bool> isLocationPermissionGranted() async {
    try {
      final permission = await checkPermission();
      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  /// Restore last known position from secure storage if in-memory position is null
  Future<Position?> restoreLastKnownPosition() async {
    if (_currentPosition != null) return _currentPosition;
    try {
      final latStr = await _storage.read(key: _lastLatitudeKey);
      final lngStr = await _storage.read(key: _lastLongitudeKey);
      if (latStr != null && lngStr != null) {
        final lat = double.tryParse(latStr);
        final lng = double.tryParse(lngStr);
        if (lat != null && lng != null) {
          final pos = Position(
            latitude: lat,
            longitude: lng,
            timestamp: DateTime.now(),
            accuracy: 10.0,
            altitude: 0.0,
            altitudeAccuracy: 0.0,
            heading: 0.0,
            headingAccuracy: 0.0,
            speed: 0.0,
            speedAccuracy: 0.0,
          );
          _currentPosition = pos;
          return pos;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Persist position to memory, stream, and secure storage
  Future<void> _persistPosition(Position position) async {
    _currentPosition = position;
    _positionController.add(position);
    try {
      await _storage.write(
        key: _lastLatitudeKey,
        value: position.latitude.toString(),
      );
      await _storage.write(
        key: _lastLongitudeKey,
        value: position.longitude.toString(),
      );
    } catch (_) {}
  }

  /// Check whether location was already enabled once (either actively granted
  /// or stored in persistent storage from a previous grant).
  Future<bool> hasLocationBeenEnabled() async {
    if (_inMemoryEnabledOnce) {
      if (_currentPosition == null) {
        await restoreLastKnownPosition();
      }
      return true;
    }
    if (await isLocationPermissionGranted()) {
      _inMemoryEnabledOnce = true;
      if (_currentPosition == null) {
        await restoreLastKnownPosition();
      }
      return true;
    }
    try {
      final val = await _storage.read(key: _locationEnabledKey);
      if (val == 'true') {
        _inMemoryEnabledOnce = true;
        if (_currentPosition == null) {
          await restoreLastKnownPosition();
        }
        return true;
      }
    } catch (_) {}
    return false;
  }

  /// Mark location as enabled once (persisted to secure storage)
  Future<void> markLocationEnabled() async {
    _inMemoryEnabledOnce = true;
    try {
      await _storage.write(key: _locationEnabledKey, value: 'true');
    } catch (_) {}
  }

  /// Reset the enabled-once flag (useful for tests or logout)
  Future<void> resetLocationEnabled() async {
    _inMemoryEnabledOnce = false;
    _currentPosition = null;
    try {
      await _storage.delete(key: _locationEnabledKey);
      await _storage.delete(key: _lastLatitudeKey);
      await _storage.delete(key: _lastLongitudeKey);
    } catch (_) {}
  }

  /// Check whether device location services (GPS) are enabled
  Future<bool> isLocationServiceEnabled() async {
    try {
      return await _geo.isLocationServiceEnabled();
    } catch (e) {
      debugPrint('DeviceLocationService: Error checking location service: $e');
      return false;
    }
  }

  /// Check current permission status without prompting
  Future<LocationPermission> checkPermission() async {
    try {
      return await _geo.checkPermission();
    } catch (e) {
      debugPrint('DeviceLocationService: Error checking permission: $e');
      return LocationPermission.denied;
    }
  }

  /// Request permission from user
  Future<LocationPermission> requestPermission() async {
    try {
      return await _geo.requestPermission();
    } catch (e) {
      debugPrint('DeviceLocationService: Error requesting permission: $e');
      return LocationPermission.denied;
    }
  }

  /// Comprehensive check: requests permission if needed, checks service,
  /// and fetches the device's current GPS location.
  Future<LocationPermissionResult> requestLocationAccessAndGetCurrentPosition({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      // 1. Check if GPS / Location services are enabled
      final isEnabled = await isLocationServiceEnabled();
      if (!isEnabled) {
        return const LocationPermissionResult(
          granted: false,
          serviceEnabled: false,
          permission: LocationPermission.denied,
          errorMessage:
              'Location services are disabled on your device. Please enable GPS in device settings.',
        );
      }

      // 2. Check and request permission
      var permission = await checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationPermissionResult(
          granted: false,
          serviceEnabled: true,
          permission: LocationPermission.denied,
          errorMessage:
              'Location permission was denied. Location access is needed to track runs and claim turf.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationPermissionResult(
          granted: false,
          serviceEnabled: true,
          permission: LocationPermission.deniedForever,
          errorMessage:
              'Location permission is permanently denied. Please enable it in App Settings.',
        );
      }

      // 3. Permission is granted (whileInUse or always) - mark enabled and obtain current location
      await markLocationEnabled();
      Position? position;
      try {
        position = await _geo.getCurrentPosition(
          locationSettings: LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: timeout,
          ),
        );
      } catch (e) {
        debugPrint(
            'DeviceLocationService: getCurrentPosition timed out or failed: $e');
        try {
          position = await _geo.getLastKnownPosition();
        } catch (_) {}
      }

      if (position != null) {
        await _persistPosition(position);
      }

      return LocationPermissionResult(
        granted: true,
        serviceEnabled: true,
        permission: permission,
        position: position,
      );
    } catch (e) {
      debugPrint('DeviceLocationService: Unexpected error: $e');
      return LocationPermissionResult(
        granted: false,
        serviceEnabled: false,
        permission: LocationPermission.denied,
        errorMessage: 'Unable to check location: $e',
      );
    }
  }

  /// Get current or last known position if permission is already granted
  Future<Position?> getCurrentPosition({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      try {
        final lastKnown = await _geo.getLastKnownPosition();
        if (lastKnown != null) {
          await _persistPosition(lastKnown);
        }
      } catch (_) {}

      final position = await _geo.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      );
      await _persistPosition(position);
      return position;
    } catch (e) {
      debugPrint('DeviceLocationService: getCurrentPosition error: $e');
      if (_currentPosition != null) {
        return _currentPosition;
      }
      return await restoreLastKnownPosition();
    }
  }

  /// Open device app settings
  Future<bool> openAppSettings() async {
    try {
      return await _geo.openAppSettings();
    } catch (e) {
      debugPrint('DeviceLocationService: Error opening app settings: $e');
      return false;
    }
  }

  /// Open device location settings
  Future<bool> openLocationSettings() async {
    try {
      return await _geo.openLocationSettings();
    } catch (e) {
      debugPrint('DeviceLocationService: Error opening location settings: $e');
      return false;
    }
  }

  /// Platform settings for run tracking. On Android this runs a foreground
  /// service so GPS keeps recording while the screen is off or in a pocket.
  @visibleForTesting
  static LocationSettings trackingSettings({
    required LocationAccuracy accuracy,
    required int distanceFilter,
  }) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        intervalDuration: const Duration(seconds: 2),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'BASER is tracking your run',
          notificationText: 'GPS stays on until you finish the run.',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        activityType: ActivityType.fitness,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
      );
    }
    return LocationSettings(accuracy: accuracy, distanceFilter: distanceFilter);
  }

  /// Start streaming position updates (for live run tracking)
  void startTracking({
    LocationAccuracy accuracy = LocationAccuracy.bestForNavigation,
    int distanceFilter = 3,
  }) {
    try {
      _positionSubscription?.cancel();
      _positionSubscription = _geo
          .getPositionStream(
        locationSettings: trackingSettings(
          accuracy: accuracy,
          distanceFilter: distanceFilter,
        ),
      )
          .listen(
        (pos) {
          _persistPosition(pos);
        },
        onError: (err) {
          debugPrint('DeviceLocationService: Position stream error: $err');
        },
      );
    } catch (e) {
      debugPrint('DeviceLocationService: Failed to start tracking: $e');
    }
  }

  /// Stop streaming position updates
  void stopTracking() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
  }
}
