class ProfileStats {
  final int totalRuns;
  final double totalKm;
  final double totalDurationHours;
  final int basesClaimed;
  final int basesHeld;
  final String? avgPace;

  const ProfileStats({
    required this.totalRuns,
    required this.totalKm,
    required this.totalDurationHours,
    required this.basesClaimed,
    required this.basesHeld,
    this.avgPace,
  });

  factory ProfileStats.fromJson(Map<String, dynamic> json) {
    return ProfileStats(
      totalRuns: (json['total_runs'] as num?)?.toInt() ?? 0,
      totalKm: (json['total_km'] as num?)?.toDouble() ?? 0.0,
      totalDurationHours:
          (json['total_duration_hours'] as num?)?.toDouble() ?? 0.0,
      basesClaimed: (json['bases_claimed'] as num?)?.toInt() ?? 0,
      basesHeld: (json['bases_held'] as num?)?.toInt() ?? 0,
      avgPace: json['avg_pace'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'total_runs': totalRuns,
        'total_km': totalKm,
        'total_duration_hours': totalDurationHours,
        'bases_claimed': basesClaimed,
        'bases_held': basesHeld,
        if (avgPace != null) 'avg_pace': avgPace,
      };

  ProfileStats copyWith({
    int? totalRuns,
    double? totalKm,
    double? totalDurationHours,
    int? basesClaimed,
    int? basesHeld,
    String? avgPace,
  }) {
    return ProfileStats(
      totalRuns: totalRuns ?? this.totalRuns,
      totalKm: totalKm ?? this.totalKm,
      totalDurationHours: totalDurationHours ?? this.totalDurationHours,
      basesClaimed: basesClaimed ?? this.basesClaimed,
      basesHeld: basesHeld ?? this.basesHeld,
      avgPace: avgPace ?? this.avgPace,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProfileStats &&
          runtimeType == other.runtimeType &&
          totalRuns == other.totalRuns &&
          totalKm == other.totalKm &&
          totalDurationHours == other.totalDurationHours &&
          basesClaimed == other.basesClaimed &&
          basesHeld == other.basesHeld &&
          avgPace == other.avgPace;

  @override
  int get hashCode =>
      totalRuns.hashCode ^
      totalKm.hashCode ^
      totalDurationHours.hashCode ^
      basesClaimed.hashCode ^
      basesHeld.hashCode ^
      avgPace.hashCode;
}
