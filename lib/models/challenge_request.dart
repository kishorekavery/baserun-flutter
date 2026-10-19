class ChallengeRequest {
  final String challengerId;

  const ChallengeRequest({
    required this.challengerId,
  });

  factory ChallengeRequest.fromJson(Map<String, dynamic> json) {
    return ChallengeRequest(
      challengerId: json['challenger_id']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'challenger_id': challengerId,
      };

  ChallengeRequest copyWith({
    String? challengerId,
  }) {
    return ChallengeRequest(
      challengerId: challengerId ?? this.challengerId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChallengeRequest &&
          runtimeType == other.runtimeType &&
          challengerId == other.challengerId;

  @override
  int get hashCode => challengerId.hashCode;
}
