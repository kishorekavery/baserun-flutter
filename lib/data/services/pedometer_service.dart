import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:pedometer/pedometer.dart';

/// Service responsible for real-time pedometer step counting and calculation.
class PedometerService {
  PedometerService({
    Stream<StepCount>? stepCountStream,
    Stream<int>? rawStepStream,
  })  : _customStepStream = stepCountStream,
        _rawStepStream = rawStepStream;

  static final PedometerService _instance = PedometerService._internal();
  factory PedometerService.instance() => _instance;
  PedometerService._internal()
      : _customStepStream = null,
        _rawStepStream = null;

  final Stream<StepCount>? _customStepStream;
  final Stream<int>? _rawStepStream;
  StreamSubscription<dynamic>? _subscription;
  final StreamController<int> _stepCountController =
      StreamController<int>.broadcast();

  int? _initialHardwareSteps;
  int _currentSteps = 0;
  bool _isHardwareSensorAvailable = true;

  Stream<int> get stepStream => _stepCountController.stream;
  int get currentSteps => _currentSteps;
  bool get isHardwareSensorAvailable => _isHardwareSensorAvailable;

  /// Start listening to pedometer hardware sensor stream.
  void start() {
    _subscription?.cancel();

    if (_rawStepStream != null) {
      _subscription = _rawStepStream.listen(
        _onRawStepCount,
        onError: _onStepCountError,
        cancelOnError: false,
      );
      return;
    }

    final stream = _customStepStream ?? Pedometer.stepCountStream;
    _subscription = stream.listen(
      _onStepCount,
      onError: _onStepCountError,
      cancelOnError: false,
    );
  }

  void _onStepCount(StepCount event) {
    _onRawStepCount(event.steps);
  }

  void _onRawStepCount(int steps) {
    _isHardwareSensorAvailable = true;
    _initialHardwareSteps ??= steps;

    final sessionSteps = steps - _initialHardwareSteps!;
    if (sessionSteps >= 0) {
      _currentSteps = sessionSteps;
      _stepCountController.add(_currentSteps);
    }
  }

  void _onStepCountError(dynamic error) {
    debugPrint('PedometerService: Hardware step sensor error: $error');
    _isHardwareSensorAvailable = false;
  }

  /// Reset step counters for a new run session
  void reset() {
    _initialHardwareSteps = null;
    _currentSteps = 0;
  }

  /// Stop listening and cancel stream subscription
  void stop() {
    _subscription?.cancel();
    _subscription = null;
  }

  void dispose() {
    stop();
    _stepCountController.close();
  }
}
