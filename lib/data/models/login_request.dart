class LoginRequest {
  final String? username;
  final String? email;
  final String password;

  const LoginRequest({
    this.username,
    this.email,
    required this.password,
  }) : assert(username != null || email != null,
            'Either username or email must be provided');

  factory LoginRequest.fromJson(Map<String, dynamic> json) {
    return LoginRequest(
      username: json['username'] as String?,
      email: json['email'] as String?,
      password: json['password'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'password': password,
    };
    if (username != null) map['username'] = username;
    if (email != null) map['email'] = email;
    return map;
  }

  LoginRequest copyWith({
    String? username,
    String? email,
    String? password,
  }) {
    return LoginRequest(
      username: username ?? this.username,
      email: email ?? this.email,
      password: password ?? this.password,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoginRequest &&
          runtimeType == other.runtimeType &&
          username == other.username &&
          email == other.email &&
          password == other.password;

  @override
  int get hashCode => username.hashCode ^ email.hashCode ^ password.hashCode;
}
