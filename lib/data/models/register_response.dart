class RegisterResponse {
  final String message;
  final String? token;
  final String? accessToken;
  final String? userId;
  final String tokenType;
  final String? sessionId;
  final int expiresIn;
  final String? expiresAt;

  const RegisterResponse({
    this.message = 'user created',
    this.token,
    this.accessToken,
    this.userId,
    this.tokenType = 'bearer',
    this.sessionId,
    this.expiresIn = 86400,
    this.expiresAt,
  });

  factory RegisterResponse.fromJson(Map<String, dynamic> json) {
    return RegisterResponse(
      message: json['message']?.toString() ?? 'user created',
      token: json['token'] as String?,
      accessToken: (json['access_token'] ?? json['token']) as String?,
      userId: json['user_id']?.toString(),
      tokenType: json['token_type'] as String? ?? 'bearer',
      sessionId: (json['session_id'] ?? json['sessionId']) as String?,
      expiresIn: json['expires_in'] as int? ?? 86400,
      expiresAt: (json['expires_at'] ?? json['expiresAt']) as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'message': message,
        if (token != null) 'token': token,
        if (accessToken != null) 'access_token': accessToken,
        if (userId != null) 'user_id': userId,
        'token_type': tokenType,
        if (sessionId != null) 'session_id': sessionId,
        'expires_in': expiresIn,
        if (expiresAt != null) 'expires_at': expiresAt,
      };

  RegisterResponse copyWith({
    String? message,
    String? token,
    String? accessToken,
    String? userId,
    String? tokenType,
    String? sessionId,
    int? expiresIn,
    String? expiresAt,
  }) {
    return RegisterResponse(
      message: message ?? this.message,
      token: token ?? this.token,
      accessToken: accessToken ?? this.accessToken,
      userId: userId ?? this.userId,
      tokenType: tokenType ?? this.tokenType,
      sessionId: sessionId ?? this.sessionId,
      expiresIn: expiresIn ?? this.expiresIn,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RegisterResponse &&
          runtimeType == other.runtimeType &&
          message == other.message &&
          token == other.token &&
          accessToken == other.accessToken &&
          userId == other.userId &&
          tokenType == other.tokenType &&
          sessionId == other.sessionId &&
          expiresIn == other.expiresIn &&
          expiresAt == other.expiresAt;

  @override
  int get hashCode =>
      message.hashCode ^
      token.hashCode ^
      accessToken.hashCode ^
      userId.hashCode ^
      tokenType.hashCode ^
      sessionId.hashCode ^
      expiresIn.hashCode ^
      expiresAt.hashCode;
}
