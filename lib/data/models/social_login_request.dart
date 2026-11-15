import 'package:run_to_claim/data/models/enums.dart';

class SocialLoginRequest {
  final SocialProvider provider;
  final String token;
  final String? email;
  final String? name;

  const SocialLoginRequest({
    required this.provider,
    required this.token,
    this.email,
    this.name,
  });

  factory SocialLoginRequest.fromJson(Map<String, dynamic> json) {
    return SocialLoginRequest(
      provider:
          SocialProvider.fromJson(json['provider'] as String? ?? 'google'),
      token: json['token'] as String? ?? '',
      email: json['email'] as String?,
      name: json['name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'provider': provider.toJson(),
      'token': token,
    };
    if (email != null) map['email'] = email;
    if (name != null) map['name'] = name;
    return map;
  }

  SocialLoginRequest copyWith({
    SocialProvider? provider,
    String? token,
    String? email,
    String? name,
  }) {
    return SocialLoginRequest(
      provider: provider ?? this.provider,
      token: token ?? this.token,
      email: email ?? this.email,
      name: name ?? this.name,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SocialLoginRequest &&
          runtimeType == other.runtimeType &&
          provider == other.provider &&
          token == other.token &&
          email == other.email &&
          name == other.name;

  @override
  int get hashCode =>
      provider.hashCode ^ token.hashCode ^ email.hashCode ^ name.hashCode;
}
