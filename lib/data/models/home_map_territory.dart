class HomeMapTerritory {
  final int id;
  final String name;
  final String ownerId;
  final String ownerUsername;
  final String ownerColor;
  final int? clubId;
  final String? clubName;
  final String? clubColor;
  final String status;
  final double areaKm2;
  final int? defenseLevel;
  final String polygonWkt;
  final bool isUserTerritory;
  final bool isClubTerritory;

  const HomeMapTerritory({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.ownerUsername,
    required this.ownerColor,
    this.clubId,
    this.clubName,
    this.clubColor,
    this.status = 'active',
    required this.areaKm2,
    this.defenseLevel,
    required this.polygonWkt,
    required this.isUserTerritory,
    required this.isClubTerritory,
  });

  factory HomeMapTerritory.fromJson(Map<String, dynamic> json) {
    return HomeMapTerritory(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      ownerId: json['owner_id']?.toString() ?? '',
      ownerUsername: json['owner_username'] as String? ?? '',
      ownerColor: json['owner_color'] as String? ?? '#00E5FF',
      clubId: (json['club_id'] as num?)?.toInt(),
      clubName: json['club_name'] as String?,
      clubColor: json['club_color'] as String?,
      status: json['status'] as String? ?? 'active',
      areaKm2: (json['area_km2'] as num?)?.toDouble() ?? 0.0,
      defenseLevel: (json['defense_level'] as num?)?.toInt(),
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
        if (clubId != null) 'club_id': clubId,
        if (clubName != null) 'club_name': clubName,
        if (clubColor != null) 'club_color': clubColor,
        'status': status,
        'area_km2': areaKm2,
        if (defenseLevel != null) 'defense_level': defenseLevel,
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
    int? clubId,
    String? clubName,
    String? clubColor,
    String? status,
    double? areaKm2,
    int? defenseLevel,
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
      clubId: clubId ?? this.clubId,
      clubName: clubName ?? this.clubName,
      clubColor: clubColor ?? this.clubColor,
      status: status ?? this.status,
      areaKm2: areaKm2 ?? this.areaKm2,
      defenseLevel: defenseLevel ?? this.defenseLevel,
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
          clubId == other.clubId &&
          clubName == other.clubName &&
          clubColor == other.clubColor &&
          status == other.status &&
          areaKm2 == other.areaKm2 &&
          defenseLevel == other.defenseLevel &&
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
      clubId.hashCode ^
      clubName.hashCode ^
      clubColor.hashCode ^
      status.hashCode ^
      areaKm2.hashCode ^
      defenseLevel.hashCode ^
      polygonWkt.hashCode ^
      isUserTerritory.hashCode ^
      isClubTerritory.hashCode;
}
