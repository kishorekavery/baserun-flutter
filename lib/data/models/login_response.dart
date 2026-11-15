class LoginResponse {
  final String accessToken;
  final String? token;
  final String tokenType;
  final String message;
  final int expiresIn;
  final String? sessionId;
  final String? expiresAt;
  final String? userId;
  final bool? isNewUser;

  const LoginResponse({
    required this.accessToken,
    this.token,
    this.tokenType = 'bearer',
    this.message = 'login successful',
    this.expiresIn = 86400,
    this.sessionId,
    this.expiresAt,
    this.userId,
    this.isNewUser,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      accessToken: (json['access_token'] ?? json['token'] ?? '').toString(),
      token: json['token'] as String?,
      tokenType: json['token_type'] as String? ?? 'bearer',
      message: json['message']?.toString() ?? 'login successful',
      expiresIn: (json['expires_in'] as num?)?.toInt() ?? 86400,
      sessionId: (json['session_id'] ?? json['sessionId'])?.toString(),
      expiresAt: (json['expires_at'] ?? json['expiresAt'])?.toString(),
      userId: json['user_id']?.toString(),
      isNewUser: json['is_new_user'] as bool?,
    );
  }

  Map<String, dynamic> toJson() => {
        'access_token': accessToken,
        if (token != null) 'token': token,
        'token_type': tokenType,
        'message': message,
        'expires_in': expiresIn,
        if (sessionId != null) 'session_id': sessionId,
        if (expiresAt != null) 'expires_at': expiresAt,
        if (userId != null) 'user_id': userId,
        if (isNewUser != null) 'is_new_user': isNewUser,
      };

  LoginResponse copyWith({
    String? accessToken,
    String? token,
    String? tokenType,
    String? message,
    int? expiresIn,
    String? sessionId,
    String? expiresAt,
    String? userId,
    bool? isNewUser,
  }) {
    return LoginResponse(
      accessToken: accessToken ?? this.accessToken,
      token: token ?? this.token,
      tokenType: tokenType ?? this.tokenType,
      message: message ?? this.message,
      expiresIn: expiresIn ?? this.expiresIn,
      sessionId: sessionId ?? this.sessionId,
      expiresAt: expiresAt ?? this.expiresAt,
      userId: userId ?? this.userId,
      isNewUser: isNewUser ?? this.isNewUser,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoginResponse &&
          runtimeType == other.runtimeType &&
          accessToken == other.accessToken &&
          token == other.token &&
          tokenType == other.tokenType &&
          message == other.message &&
          expiresIn == other.expiresIn &&
          sessionId == other.sessionId &&
          expiresAt == other.expiresAt &&
          userId == other.userId &&
          isNewUser == other.isNewUser;

  @override
  int get hashCode =>
      accessToken.hashCode ^
      token.hashCode ^
      tokenType.hashCode ^
      message.hashCode ^
      expiresIn.hashCode ^
      sessionId.hashCode ^
      expiresAt.hashCode ^
      userId.hashCode ^
      isNewUser.hashCode;
}
