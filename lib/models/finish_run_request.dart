class FinishRunRequest {
  final int? steps;
  final int? calories;
  final double? elevationGainM;

  const FinishRunRequest({
    this.steps,
    this.calories,
    this.elevationGainM,
  });

  factory FinishRunRequest.fromJson(Map<String, dynamic> json) {
    return FinishRunRequest(
      steps: json['steps'] as int?,
      calories: json['calories'] as int?,
      elevationGainM: (json['elevation_gain_m'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (steps != null) map['steps'] = steps;
    if (calories != null) map['calories'] = calories;
    if (elevationGainM != null) map['elevation_gain_m'] = elevationGainM;
    return map;
  }

  FinishRunRequest copyWith({
    int? steps,
    int? calories,
    double? elevationGainM,
  }) {
    return FinishRunRequest(
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      elevationGainM: elevationGainM ?? this.elevationGainM,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinishRunRequest &&
          runtimeType == other.runtimeType &&
          steps == other.steps &&
          calories == other.calories &&
          elevationGainM == other.elevationGainM;

  @override
  int get hashCode => steps.hashCode ^ calories.hashCode ^ elevationGainM.hashCode;
}
