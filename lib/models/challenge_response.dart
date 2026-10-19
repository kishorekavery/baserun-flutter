class ChallengeResponse {
  final String challengeId;
  final int territoryId;
  final String territoryName;
  final String currentOwner;
  final String challengerId;
  final String status;
  final String instructions;

  const ChallengeResponse({
    required this.challengeId,
    required this.territoryId,
    required this.territoryName,
    required this.currentOwner,
    required this.challengerId,
    required this.status,
    required this.instructions,
  });

  factory ChallengeResponse.fromJson(Map<String, dynamic> json) {
    return ChallengeResponse(
      challengeId: json['challenge_id'] as String? ?? '',
      territoryId: json['territory_id'] as int? ?? 0,
      territoryName: json['territory_name'] as String? ?? '',
      currentOwner: json['current_owner'] as String? ?? '',
      challengerId: json['challenger_id']?.toString() ?? '',
      status: json['status'] as String? ?? '',
      instructions: json['instructions'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'challenge_id': challengeId,
        'territory_id': territoryId,
        'territory_name': territoryName,
        'current_owner': currentOwner,
        'challenger_id': challengerId,
        'status': status,
        'instructions': instructions,
      };

  ChallengeResponse copyWith({
    String? challengeId,
    int? territoryId,
    String? territoryName,
    String? currentOwner,
    String? challengerId,
    String? status,
    String? instructions,
  }) {
    return ChallengeResponse(
      challengeId: challengeId ?? this.challengeId,
      territoryId: territoryId ?? this.territoryId,
      territoryName: territoryName ?? this.territoryName,
      currentOwner: currentOwner ?? this.currentOwner,
      challengerId: challengerId ?? this.challengerId,
      status: status ?? this.status,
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
          instructions == other.instructions;

  @override
  int get hashCode =>
      challengeId.hashCode ^
      territoryId.hashCode ^
      territoryName.hashCode ^
      currentOwner.hashCode ^
      challengerId.hashCode ^
      status.hashCode ^
      instructions.hashCode;
}
