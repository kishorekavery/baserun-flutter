class ChallengeResponse {
  final String challengeId;
  final int territoryId;
  final String territoryName;
  final String currentOwner;
  final String challengerId;
  final String status;
  final String? targetPace;
  final double? targetDistanceKm;
  final String instructions;

  const ChallengeResponse({
    required this.challengeId,
    required this.territoryId,
    required this.territoryName,
    required this.currentOwner,
    required this.challengerId,
    required this.status,
    this.targetPace,
    this.targetDistanceKm,
    required this.instructions,
  });

  factory ChallengeResponse.fromJson(Map<String, dynamic> json) {
    return ChallengeResponse(
      challengeId: json['challenge_id']?.toString() ?? '',
      territoryId: (json['territory_id'] as num?)?.toInt() ?? 0,
      territoryName: json['territory_name'] as String? ?? '',
      currentOwner: json['current_owner'] as String? ?? '',
      challengerId: json['challenger_id']?.toString() ?? '',
      status: json['status'] as String? ?? '',
      targetPace: json['target_pace'] as String?,
      targetDistanceKm: (json['target_distance_km'] as num?)?.toDouble(),
      instructions: (json['instructions'] ?? json['message'])?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'challenge_id': challengeId,
        'territory_id': territoryId,
        'territory_name': territoryName,
        'current_owner': currentOwner,
        'challenger_id': challengerId,
        'status': status,
        if (targetPace != null) 'target_pace': targetPace,
        if (targetDistanceKm != null) 'target_distance_km': targetDistanceKm,
        'instructions': instructions,
      };

  ChallengeResponse copyWith({
    String? challengeId,
    int? territoryId,
    String? territoryName,
    String? currentOwner,
    String? challengerId,
    String? status,
    String? targetPace,
    double? targetDistanceKm,
    String? instructions,
  }) {
    return ChallengeResponse(
      challengeId: challengeId ?? this.challengeId,
      territoryId: territoryId ?? this.territoryId,
      territoryName: territoryName ?? this.territoryName,
      currentOwner: currentOwner ?? this.currentOwner,
      challengerId: challengerId ?? this.challengerId,
      status: status ?? this.status,
      targetPace: targetPace ?? this.targetPace,
      targetDistanceKm: targetDistanceKm ?? this.targetDistanceKm,
      instructions: instructions ?? this.instructions,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChallengeResponse &&
          runtimeType == other.runtimeType &&
          challengeId == other.challengeId &&
          territoryId == other.territoryId &&
          territoryName == other.territoryName &&
          currentOwner == other.currentOwner &&
          challengerId == other.challengerId &&
          status == other.status &&
          targetPace == other.targetPace &&
          targetDistanceKm == other.targetDistanceKm &&
          instructions == other.instructions;

  @override
  int get hashCode =>
      challengeId.hashCode ^
      territoryId.hashCode ^
      territoryName.hashCode ^
      currentOwner.hashCode ^
      challengerId.hashCode ^
      status.hashCode ^
      targetPace.hashCode ^
      targetDistanceKm.hashCode ^
      instructions.hashCode;
}
