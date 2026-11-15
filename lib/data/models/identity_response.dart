class IdentityResponse {
  final String userId;
  final String username;
  final String territoryColor;
  final String avatarUrl;
  final String? bio;
  final int? clubId;
  final String? clubName;
  final String message;

  const IdentityResponse({
    required this.userId,
    required this.username,
    required this.territoryColor,
    required this.avatarUrl,
    this.bio,
    this.clubId,
    this.clubName,
    required this.message,
  });

  factory IdentityResponse.fromJson(Map<String, dynamic> json) {
    return IdentityResponse(
      userId: json['user_id']?.toString() ?? '',
      username: json['username'] as String? ?? '',
      territoryColor: json['territory_color'] as String? ?? '#00E5FF',
      avatarUrl: json['avatar_url'] as String? ?? '',
      bio: json['bio'] as String?,
      clubId: (json['club_id'] as num?)?.toInt(),
      clubName: json['club_name'] as String?,
      message: json['message'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'username': username,
        'territory_color': territoryColor,
        'avatar_url': avatarUrl,
        if (bio != null) 'bio': bio,
        if (clubId != null) 'club_id': clubId,
        if (clubName != null) 'club_name': clubName,
        'message': message,
      };

  IdentityResponse copyWith({
    String? userId,
    String? username,
    String? territoryColor,
    String? avatarUrl,
    String? bio,
    int? clubId,
    String? clubName,
    String? message,
  }) {
    return IdentityResponse(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      territoryColor: territoryColor ?? this.territoryColor,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      clubId: clubId ?? this.clubId,
      clubName: clubName ?? this.clubName,
      message: message ?? this.message,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IdentityResponse &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          username == other.username &&
          territoryColor == other.territoryColor &&
          avatarUrl == other.avatarUrl &&
          bio == other.bio &&
          clubId == other.clubId &&
          clubName == other.clubName &&
          message == other.message;

  @override
  int get hashCode =>
      userId.hashCode ^
      username.hashCode ^
      territoryColor.hashCode ^
      avatarUrl.hashCode ^
      bio.hashCode ^
      clubId.hashCode ^
      clubName.hashCode ^
      message.hashCode;
}
