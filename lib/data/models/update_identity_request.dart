class UpdateIdentityRequest {
  final String? userId;
  final String? username;
  final String? territoryColor;
  final String? avatarUrl;
  final String? firstName;
  final String? lastName;
  final String? bio;
  final String? city;

  const UpdateIdentityRequest({
    this.userId,
    this.username,
    this.territoryColor,
    this.avatarUrl,
    this.firstName,
    this.lastName,
    this.bio,
    this.city,
  });

  factory UpdateIdentityRequest.fromJson(Map<String, dynamic> json) {
    return UpdateIdentityRequest(
      userId: json['user_id']?.toString(),
      username: json['username'] as String?,
      territoryColor: json['territory_color'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      firstName: json['first_name'] as String?,
      lastName: json['last_name'] as String?,
      bio: json['bio'] as String?,
      city: json['city'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        if (userId != null) 'user_id': userId,
        if (username != null) 'username': username,
        if (territoryColor != null) 'territory_color': territoryColor,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
        if (firstName != null) 'first_name': firstName,
        if (lastName != null) 'last_name': lastName,
        if (bio != null) 'bio': bio,
        if (city != null) 'city': city,
      };

  UpdateIdentityRequest copyWith({
    String? userId,
    String? username,
    String? territoryColor,
    String? avatarUrl,
    String? firstName,
    String? lastName,
    String? bio,
    String? city,
  }) {
    return UpdateIdentityRequest(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      territoryColor: territoryColor ?? this.territoryColor,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      bio: bio ?? this.bio,
      city: city ?? this.city,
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
          avatarUrl == other.avatarUrl &&
          firstName == other.firstName &&
          lastName == other.lastName &&
          bio == other.bio &&
          city == other.city;

  @override
  int get hashCode =>
      userId.hashCode ^
      username.hashCode ^
      territoryColor.hashCode ^
      avatarUrl.hashCode ^
      firstName.hashCode ^
      lastName.hashCode ^
      bio.hashCode ^
      city.hashCode;
}
