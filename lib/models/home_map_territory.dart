class HomeMapTerritory {
  final int id;
  final String name;
  final String ownerId;
  final String ownerUsername;
  final String ownerColor;
  final String? clubName;
  final String? clubColor;
  final double areaKm2;
  final String polygonWkt;
  final bool isUserTerritory;
  final bool isClubTerritory;

  const HomeMapTerritory({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.ownerUsername,
    required this.ownerColor,
    this.clubName,
    this.clubColor,
    required this.areaKm2,
    required this.polygonWkt,
    required this.isUserTerritory,
    required this.isClubTerritory,
  });

  factory HomeMapTerritory.fromJson(Map<String, dynamic> json) {
    return HomeMapTerritory(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      ownerId: json['owner_id']?.toString() ?? '',
      ownerUsername: json['owner_username'] as String? ?? '',
      ownerColor: json['owner_color'] as String? ?? '#00E5FF',
      clubName: json['club_name'] as String?,
      clubColor: json['club_color'] as String?,
      areaKm2: (json['area_km2'] as num?)?.toDouble() ?? 0.0,
      polygonWkt: json['polygon_wkt'] as String? ?? '',
      isUserTerritory: json['is_user_territory'] as bool? ?? false,
      isClubTerritory: json['is_club_territory'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'owner_id': ownerId,
        'owner_username': ownerUsername,
        'owner_color': ownerColor,
        if (clubName != null) 'club_name': clubName,
        if (clubColor != null) 'club_color': clubColor,
        'area_km2': areaKm2,
        'polygon_wkt': polygonWkt,
        'is_user_territory': isUserTerritory,
        'is_club_territory': isClubTerritory,
      };

  HomeMapTerritory copyWith({
    int? id,
    String? name,
    String? ownerId,
    String? ownerUsername,
    String? ownerColor,
    String? clubName,
    String? clubColor,
    double? areaKm2,
    String? polygonWkt,
    bool? isUserTerritory,
    bool? isClubTerritory,
  }) {
    return HomeMapTerritory(
      id: id ?? this.id,
      name: name ?? this.name,
      ownerId: ownerId ?? this.ownerId,
      ownerUsername: ownerUsername ?? this.ownerUsername,
      ownerColor: ownerColor ?? this.ownerColor,
      clubName: clubName ?? this.clubName,
      clubColor: clubColor ?? this.clubColor,
      areaKm2: areaKm2 ?? this.areaKm2,
      polygonWkt: polygonWkt ?? this.polygonWkt,
      isUserTerritory: isUserTerritory ?? this.isUserTerritory,
      isClubTerritory: isClubTerritory ?? this.isClubTerritory,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeMapTerritory &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          ownerId == other.ownerId &&
          ownerUsername == other.ownerUsername &&
          ownerColor == other.ownerColor &&
          clubName == other.clubName &&
          clubColor == other.clubColor &&
          areaKm2 == other.areaKm2 &&
          polygonWkt == other.polygonWkt &&
          isUserTerritory == other.isUserTerritory &&
          isClubTerritory == other.isClubTerritory;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      ownerId.hashCode ^
      ownerUsername.hashCode ^
      ownerColor.hashCode ^
      clubName.hashCode ^
      clubColor.hashCode ^
      areaKm2.hashCode ^
      polygonWkt.hashCode ^
      isUserTerritory.hashCode ^
      isClubTerritory.hashCode;
}
