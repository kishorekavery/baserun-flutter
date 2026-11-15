class JoinClubResponse {
  final String status;
  final String message;
  final int? clubId;
  final String? clubName;
  final int? territoriesTransferred;

  const JoinClubResponse({
    required this.status,
    required this.message,
    this.clubId,
    this.clubName,
    this.territoriesTransferred,
  });

  factory JoinClubResponse.fromJson(Map<String, dynamic> json) {
    return JoinClubResponse(
      status: json['status'] as String? ?? 'success',
      message: json['message'] as String? ?? '',
      clubId: (json['club_id'] as num?)?.toInt(),
      clubName: json['club_name'] as String?,
      territoriesTransferred:
          (json['territories_transferred'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'message': message,
        if (clubId != null) 'club_id': clubId,
        if (clubName != null) 'club_name': clubName,
        if (territoriesTransferred != null)
          'territories_transferred': territoriesTransferred,
      };

  JoinClubResponse copyWith({
    String? status,
    String? message,
    int? clubId,
    String? clubName,
    int? territoriesTransferred,
  }) {
    return JoinClubResponse(
      status: status ?? this.status,
      message: message ?? this.message,
      clubId: clubId ?? this.clubId,
      clubName: clubName ?? this.clubName,
      territoriesTransferred:
          territoriesTransferred ?? this.territoriesTransferred,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JoinClubResponse &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          message == other.message &&
          clubId == other.clubId &&
          clubName == other.clubName &&
          territoriesTransferred == other.territoriesTransferred;

  @override
  int get hashCode =>
      status.hashCode ^
      message.hashCode ^
      clubId.hashCode ^
      clubName.hashCode ^
      territoriesTransferred.hashCode;
}
