class RegisterRequest {
  final String username;
  final String email;
  final String password;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? confirmPassword;

  const RegisterRequest({
    required this.username,
    required this.email,
    required this.password,
    this.firstName = 'Runner',
    this.lastName,
    this.phone,
    this.confirmPassword,
  });

  factory RegisterRequest.fromJson(Map<String, dynamic> json) {
    return RegisterRequest(
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      password: json['password'] as String? ?? '',
      firstName: json['first_name'] as String? ?? 'Runner',
      lastName: json['last_name'] as String?,
      phone: json['phone'] as String?,
      confirmPassword: json['confirm_password'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'username': username,
      'email': email,
      'password': password,
      'first_name': firstName ?? 'Runner',
    };
    if (lastName != null) map['last_name'] = lastName;
    if (phone != null) map['phone'] = phone;
    if (confirmPassword != null) map['confirm_password'] = confirmPassword;
    return map;
  }

  RegisterRequest copyWith({
    String? username,
    String? email,
    String? password,
    String? firstName,
    String? lastName,
    String? phone,
    String? confirmPassword,
  }) {
    return RegisterRequest(
      username: username ?? this.username,
      email: email ?? this.email,
      password: password ?? this.password,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      confirmPassword: confirmPassword ?? this.confirmPassword,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RegisterRequest &&
          runtimeType == other.runtimeType &&
          username == other.username &&
          email == other.email &&
          password == other.password &&
          firstName == other.firstName &&
          lastName == other.lastName &&
          phone == other.phone &&
          confirmPassword == other.confirmPassword;

  @override
  int get hashCode =>
      username.hashCode ^
      email.hashCode ^
      password.hashCode ^
      firstName.hashCode ^
      lastName.hashCode ^
      phone.hashCode ^
      confirmPassword.hashCode;
}
