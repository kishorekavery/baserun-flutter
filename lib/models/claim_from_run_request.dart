class ClaimFromRunRequest {
  final String activityId;
  final String? territoryName;

  const ClaimFromRunRequest({
    required this.activityId,
    this.territoryName,
  });

  factory ClaimFromRunRequest.fromJson(Map<String, dynamic> json) {
    return ClaimFromRunRequest(
      activityId: json['activity_id'] as String? ?? '',
      territoryName: json['territory_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'activity_id': activityId,
        if (territoryName != null) 'territory_name': territoryName,
      };

  ClaimFromRunRequest copyWith({
    String? activityId,
    String? territoryName,
  }) {
    return ClaimFromRunRequest(
      activityId: activityId ?? this.activityId,
      territoryName: territoryName ?? this.territoryName,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClaimFromRunRequest &&
          runtimeType == other.runtimeType &&
          activityId == other.activityId &&
          territoryName == other.territoryName;

  @override
  int get hashCode => activityId.hashCode ^ territoryName.hashCode;
}
