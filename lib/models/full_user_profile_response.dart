class FullUserProfileResponse {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String? lastName;
  final String avatarUrl;
  final String city;
  final String territoryColor;
  final int totalTerritories;
  final double totalKm;
  final int totalRuns;
  final int? clubId;
  final String? clubName;

  const FullUserProfileResponse({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    this.lastName,
    required this.avatarUrl,
    required this.city,
    required this.territoryColor,
    required this.totalTerritories,
    required this.totalKm,
    required this.totalRuns,
    this.clubId,
    this.clubName,
  });

  factory FullUserProfileResponse.fromJson(Map<String, dynamic> json) {
    return FullUserProfileResponse(
      id: json['id'] as int? ?? 0,
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String?,
      avatarUrl: json['avatar_url'] as String? ?? '',
      city: json['city'] as String? ?? '',
      territoryColor: json['territory_color'] as String? ?? '#00E5FF',
      totalTerritories: json['total_territories'] as int? ?? 0,
      totalKm: (json['total_km'] as num?)?.toDouble() ?? 0.0,
      totalRuns: json['total_runs'] as int? ?? 0,
      clubId: json['club_id'] as int?,
      clubName: json['club_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'first_name': firstName,
        if (lastName != null) 'last_name': lastName,
        'avatar_url': avatarUrl,
        'city': city,
        'territory_color': territoryColor,
        'total_territories': totalTerritories,
        'total_km': totalKm,
        'total_runs': totalRuns,
        if (clubId != null) 'club_id': clubId,
        if (clubName != null) 'club_name': clubName,
      };

  FullUserProfileResponse copyWith({
    int? id,
    String? username,
    String? email,
    String? firstName,
    String? lastName,
    String? avatarUrl,
    String? city,
    String? territoryColor,
    int? totalTerritories,
    double? totalKm,
    int? totalRuns,
    int? clubId,
    String? clubName,
  }) {
    return FullUserProfileResponse(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      city: city ?? this.city,
      territoryColor: territoryColor ?? this.territoryColor,
      totalTerritories: totalTerritories ?? this.totalTerritories,
      totalKm: totalKm ?? this.totalKm,
      totalRuns: totalRuns ?? this.totalRuns,
      clubId: clubId ?? this.clubId,
      clubName: clubName ?? this.clubName,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FullUserProfileResponse &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          username == other.username &&
          email == other.email &&
          firstName == other.firstName &&
          lastName == other.lastName &&
          avatarUrl == other.avatarUrl &&
          city == other.city &&
          territoryColor == other.territoryColor &&
          totalTerritories == other.totalTerritories &&
          totalKm == other.totalKm &&
          totalRuns == other.totalRuns &&
          clubId == other.clubId &&
          clubName == other.clubName;

  @override
  int get hashCode =>
      id.hashCode ^
      username.hashCode ^
      email.hashCode ^
      firstName.hashCode ^
      lastName.hashCode ^
      avatarUrl.hashCode ^
      city.hashCode ^
      territoryColor.hashCode ^
      totalTerritories.hashCode ^
      totalKm.hashCode ^
      totalRuns.hashCode ^
      clubId.hashCode ^
      clubName.hashCode;
}
