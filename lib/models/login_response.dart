class LoginResponse {
  final String accessToken;
  final String? token;
  final String tokenType;
  final String message;
  final int expiresIn;

  const LoginResponse({
    required this.accessToken,
    this.token,
    this.tokenType = 'bearer',
    this.message = 'login successful',
    this.expiresIn = 604800,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      accessToken: (json['access_token'] ?? json['token'] ?? '') as String,
      token: json['token'] as String?,
      tokenType: json['token_type'] as String? ?? 'bearer',
      message: json['message'] as String? ?? 'login successful',
      expiresIn: json['expires_in'] as int? ?? 604800,
    );
  }

  Map<String, dynamic> toJson() => {
        'access_token': accessToken,
        if (token != null) 'token': token,
        'token_type': tokenType,
        'message': message,
        'expires_in': expiresIn,
      };

  LoginResponse copyWith({
    String? accessToken,
    String? token,
    String? tokenType,
    String? message,
    int? expiresIn,
  }) {
    return LoginResponse(
      accessToken: accessToken ?? this.accessToken,
      token: token ?? this.token,
      tokenType: tokenType ?? this.tokenType,
      message: message ?? this.message,
      expiresIn: expiresIn ?? this.expiresIn,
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
          expiresIn == other.expiresIn;

  @override
  int get hashCode =>
      accessToken.hashCode ^
      token.hashCode ^
      tokenType.hashCode ^
      message.hashCode ^
      expiresIn.hashCode;
}
