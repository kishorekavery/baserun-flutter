import 'dart:async';

import 'package:run_to_claim/data/services/heading_service.dart';

/// Runs before every test file. Widget tests have no sensor platform
/// channels, so maps get a heading service with silent sensor streams.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  HeadingService.instance = HeadingService(
    accelerometer: const Stream.empty(),
    gyroscope: const Stream.empty(),
    magnetometer: const Stream.empty(),
    positions: const Stream.empty(),
  );
  await testMain();
}
