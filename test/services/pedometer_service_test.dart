import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:run_to_claim/data/services/pedometer_service.dart';

void main() {
  group('PedometerService Tests', () {
    test('Initializes with 0 steps', () {
      final service = PedometerService();
      expect(service.currentSteps, 0);
    });

    test('Computes session step count from hardware step events', () async {
      final streamController = StreamController<int>.broadcast();
      final service = PedometerService(rawStepStream: streamController.stream);

      service.start();

      final emittedSteps = <int>[];
      final sub = service.stepStream.listen(emittedSteps.add);

      // 1. Initial event: device has 10,000 steps counted since boot
      streamController.add(10000);
      await Future.delayed(Duration.zero);

      expect(service.currentSteps, 0); // delta is 0 at start

      // 2. Runner takes 50 steps
      streamController.add(10050);
      await Future.delayed(Duration.zero);

      expect(service.currentSteps, 50);

      // 3. Runner takes another 120 steps (total 170 steps)
      streamController.add(10170);
      await Future.delayed(Duration.zero);

      expect(service.currentSteps, 170);
      expect(emittedSteps, [0, 50, 170]);

      await sub.cancel();
      service.dispose();
      await streamController.close();
    });

    test('Handles hardware sensor error gracefully without crashing', () async {
      final streamController = StreamController<int>.broadcast();
      final service = PedometerService(rawStepStream: streamController.stream);

      service.start();

      streamController.addError('Sensor not supported on this device');
      await Future.delayed(Duration.zero);

      expect(service.isHardwareSensorAvailable, false);
      expect(service.currentSteps, 0);

      service.dispose();
      await streamController.close();
    });
  });
}
