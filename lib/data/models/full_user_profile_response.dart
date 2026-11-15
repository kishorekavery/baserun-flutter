import 'package:run_to_claim/data/models/profile_stats.dart';

class FullUserProfileResponse {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String? lastName;
  final String avatarUrl;
  final String? bio;
  final String city;
  final String territoryColor;
  final int totalTerritories;
  final double totalKm;
  final int totalRuns;
  final int? clubId;
  final String? clubName;
  final String? favoriteBase;
  final ProfileStats? stats;

  const FullUserProfileResponse({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    this.lastName,
    required this.avatarUrl,
    this.bio,
    required this.city,
    required this.territoryColor,
    required this.totalTerritories,
    required this.totalKm,
    required this.totalRuns,
    this.clubId,
    this.clubName,
    this.favoriteBase,
    this.stats,
  });

  factory FullUserProfileResponse.fromJson(Map<String, dynamic> json) {
    return FullUserProfileResponse(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String?,
      avatarUrl: json['avatar_url'] as String? ?? '',
      bio: json['bio'] as String?,
      city: json['city'] as String? ?? '',
      territoryColor: json['territory_color'] as String? ?? '#00E5FF',
      totalTerritories: (json['total_territories'] as num?)?.toInt() ?? 0,
      totalKm: (json['total_km'] as num?)?.toDouble() ?? 0.0,
      totalRuns: (json['total_runs'] as num?)?.toInt() ?? 0,
      clubId: (json['club_id'] as num?)?.toInt(),
      clubName: json['club_name'] as String?,
      favoriteBase: json['favorite_base'] as String?,
      stats: json['stats'] is Map<String, dynamic>
          ? ProfileStats.fromJson(json['stats'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'first_name': firstName,
        if (lastName != null) 'last_name': lastName,
        'avatar_url': avatarUrl,
        if (bio != null) 'bio': bio,
        'city': city,
        'territory_color': territoryColor,
        'total_territories': totalTerritories,
        'total_km': totalKm,
        'total_runs': totalRuns,
        if (clubId != null) 'club_id': clubId,
        if (clubName != null) 'club_name': clubName,
        if (favoriteBase != null) 'favorite_base': favoriteBase,
        if (stats != null) 'stats': stats!.toJson(),
      };

  FullUserProfileResponse copyWith({
    int? id,
    String? username,
    String? email,
    String? firstName,
    String? lastName,
    String? avatarUrl,
    String? bio,
    String? city,
    String? territoryColor,
    int? totalTerritories,
    double? totalKm,
    int? totalRuns,
    int? clubId,
    String? clubName,
    String? favoriteBase,
    ProfileStats? stats,
  }) {
    return FullUserProfileResponse(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      city: city ?? this.city,
      territoryColor: territoryColor ?? this.territoryColor,
      totalTerritories: totalTerritories ?? this.totalTerritories,
      totalKm: totalKm ?? this.totalKm,
      totalRuns: totalRuns ?? this.totalRuns,
      clubId: clubId ?? this.clubId,
      clubName: clubName ?? this.clubName,
      favoriteBase: favoriteBase ?? this.favoriteBase,
      stats: stats ?? this.stats,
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
          bio == other.bio &&
          city == other.city &&
          territoryColor == other.territoryColor &&
          totalTerritories == other.totalTerritories &&
          totalKm == other.totalKm &&
          totalRuns == other.totalRuns &&
          clubId == other.clubId &&
          clubName == other.clubName &&
          favoriteBase == other.favoriteBase &&
          stats == other.stats;

  @override
  int get hashCode =>
      id.hashCode ^
      username.hashCode ^
      email.hashCode ^
      firstName.hashCode ^
      lastName.hashCode ^
      avatarUrl.hashCode ^
      bio.hashCode ^
      city.hashCode ^
      territoryColor.hashCode ^
      totalTerritories.hashCode ^
      totalKm.hashCode ^
      totalRuns.hashCode ^
      clubId.hashCode ^
      clubName.hashCode ^
      favoriteBase.hashCode ^
      stats.hashCode;
}
