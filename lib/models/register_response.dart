class RegisterResponse {
  final String message;
  final String? token;
  final String? accessToken;
  final String? userId;

  const RegisterResponse({
    required this.message,
    this.token,
    this.accessToken,
    this.userId,
  });

  factory RegisterResponse.fromJson(Map<String, dynamic> json) {
    return RegisterResponse(
      message: json['message'] as String? ?? '',
      token: json['token'] as String?,
      accessToken: (json['access_token'] ?? json['token']) as String?,
      userId: json['user_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'message': message,
        if (token != null) 'token': token,
        if (accessToken != null) 'access_token': accessToken,
        if (userId != null) 'user_id': userId,
      };

  RegisterResponse copyWith({
    String? message,
    String? token,
    String? accessToken,
    String? userId,
  }) {
    return RegisterResponse(
      message: message ?? this.message,
      token: token ?? this.token,
      accessToken: accessToken ?? this.accessToken,
      userId: userId ?? this.userId,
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
          userId == other.userId;

  @override
  int get hashCode =>
      message.hashCode ^
      token.hashCode ^
      accessToken.hashCode ^
      userId.hashCode;
}
