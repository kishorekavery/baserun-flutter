enum DistanceUnit { km, mi }

enum PaceDisplay { pace, speed }

/// Running display preferences, kept on this device.
class RunPreferences {
  final DistanceUnit unit;
  final PaceDisplay paceDisplay;

  /// Always stored in km so switching units doesn't lose precision. 0 is off.
  final int weeklyGoalKm;

  static const int goalStepKm = 5;
  static const int maxWeeklyGoalKm = 200;
  static const double _milesPerKm = 0.621371;

  const RunPreferences({
    this.unit = DistanceUnit.km,
    this.paceDisplay = PaceDisplay.pace,
    this.weeklyGoalKm = 20,
  });

  factory RunPreferences.fromJson(Map<String, dynamic> json) {
    return RunPreferences(
      unit: DistanceUnit.values.asNameMap()[json['unit']] ?? DistanceUnit.km,
      paceDisplay: PaceDisplay.values.asNameMap()[json['pace_display']] ??
          PaceDisplay.pace,
      weeklyGoalKm: (json['weekly_goal_km'] as num?)?.toInt() ?? 20,
    );
  }

  Map<String, dynamic> toJson() => {
        'unit': unit.name,
        'pace_display': paceDisplay.name,
        'weekly_goal_km': weeklyGoalKm,
      };

  RunPreferences copyWith({
    DistanceUnit? unit,
    PaceDisplay? paceDisplay,
    int? weeklyGoalKm,
  }) {
    return RunPreferences(
      unit: unit ?? this.unit,
      paceDisplay: paceDisplay ?? this.paceDisplay,
      weeklyGoalKm: weeklyGoalKm ?? this.weeklyGoalKm,
    );
  }

  /// `20 km`, `12 mi`, or `Off`.
  String get weeklyGoalLabel {
    if (weeklyGoalKm == 0) return 'Off';
    return unit == DistanceUnit.km
        ? '$weeklyGoalKm km'
        : '${(weeklyGoalKm * _milesPerKm).round()} mi';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RunPreferences &&
          unit == other.unit &&
          paceDisplay == other.paceDisplay &&
          weeklyGoalKm == other.weeklyGoalKm;

  @override
  int get hashCode => Object.hash(unit, paceDisplay, weeklyGoalKm);
}
