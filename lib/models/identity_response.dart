class IdentityResponse {
  final String userId;
  final String username;
  final String territoryColor;
  final String avatarUrl;
  final String message;

  const IdentityResponse({
    required this.userId,
    required this.username,
    required this.territoryColor,
    required this.avatarUrl,
    required this.message,
  });

  factory IdentityResponse.fromJson(Map<String, dynamic> json) {
    return IdentityResponse(
      userId: json['user_id']?.toString() ?? '',
      username: json['username'] as String? ?? '',
      territoryColor: json['territory_color'] as String? ?? '#00E5FF',
      avatarUrl: json['avatar_url'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'username': username,
        'territory_color': territoryColor,
        'avatar_url': avatarUrl,
        'message': message,
      };

  IdentityResponse copyWith({
    String? userId,
    String? username,
    String? territoryColor,
    String? avatarUrl,
    String? message,
  }) {
    return IdentityResponse(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      territoryColor: territoryColor ?? this.territoryColor,
      avatarUrl: avatarUrl ?? this.avatarUrl,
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
          message == other.message;

  @override
  int get hashCode =>
      userId.hashCode ^
      username.hashCode ^
      territoryColor.hashCode ^
      avatarUrl.hashCode ^
      message.hashCode;
}
