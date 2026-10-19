class UpdateIdentityRequest {
  final String? userId;
  final String? username;
  final String? territoryColor;
  final String? avatarUrl;

  const UpdateIdentityRequest({
    this.userId,
    this.username,
    this.territoryColor,
    this.avatarUrl,
  });

  factory UpdateIdentityRequest.fromJson(Map<String, dynamic> json) {
    return UpdateIdentityRequest(
      userId: json['user_id']?.toString(),
      username: json['username'] as String?,
      territoryColor: json['territory_color'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (userId != null) map['user_id'] = userId;
    if (username != null) map['username'] = username;
    if (territoryColor != null) map['territory_color'] = territoryColor;
    if (avatarUrl != null) map['avatar_url'] = avatarUrl;
    return map;
  }

  UpdateIdentityRequest copyWith({
    String? userId,
    String? username,
    String? territoryColor,
    String? avatarUrl,
  }) {
    return UpdateIdentityRequest(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      territoryColor: territoryColor ?? this.territoryColor,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateIdentityRequest &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          username == other.username &&
          territoryColor == other.territoryColor &&
          avatarUrl == other.avatarUrl;

  @override
  int get hashCode =>
      userId.hashCode ^
      username.hashCode ^
      territoryColor.hashCode ^
      avatarUrl.hashCode;
}
