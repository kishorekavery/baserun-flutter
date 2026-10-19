class TerritoryDetailResponse {
  final int id;
  final String name;
  final double areaKm2;
  final double perimeterKm;
  final String claimedOn;
  final String ownerId;
  final String ownerUsername;
  final String ownerAvatar;
  final String ownerColor;
  final int totalRuns;
  final double totalKm;
  final int daysActive;
  final String polygonWkt;
  final bool isOwner;

  const TerritoryDetailResponse({
    required this.id,
    required this.name,
    required this.areaKm2,
    required this.perimeterKm,
    required this.claimedOn,
    required this.ownerId,
    required this.ownerUsername,
    required this.ownerAvatar,
    required this.ownerColor,
    required this.totalRuns,
    required this.totalKm,
    required this.daysActive,
    required this.polygonWkt,
    required this.isOwner,
  });

  factory TerritoryDetailResponse.fromJson(Map<String, dynamic> json) {
    return TerritoryDetailResponse(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      areaKm2: (json['area_km2'] as num?)?.toDouble() ?? 0.0,
      perimeterKm: (json['perimeter_km'] as num?)?.toDouble() ?? 0.0,
      claimedOn: json['claimed_on'] as String? ?? '',
      ownerId: json['owner_id']?.toString() ?? '',
      ownerUsername: json['owner_username'] as String? ?? '',
      ownerAvatar: json['owner_avatar'] as String? ?? '',
      ownerColor: json['owner_color'] as String? ?? '#00E5FF',
      totalRuns: json['total_runs'] as int? ?? 0,
      totalKm: (json['total_km'] as num?)?.toDouble() ?? 0.0,
      daysActive: json['days_active'] as int? ?? 0,
      polygonWkt: json['polygon_wkt'] as String? ?? '',
      isOwner: json['is_owner'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'area_km2': areaKm2,
        'perimeter_km': perimeterKm,
        'claimed_on': claimedOn,
        'owner_id': ownerId,
        'owner_username': ownerUsername,
        'owner_avatar': ownerAvatar,
        'owner_color': ownerColor,
        'total_runs': totalRuns,
        'total_km': totalKm,
        'days_active': daysActive,
        'polygon_wkt': polygonWkt,
        'is_owner': isOwner,
      };

  TerritoryDetailResponse copyWith({
    int? id,
    String? name,
    double? areaKm2,
    double? perimeterKm,
    String? claimedOn,
    String? ownerId,
    String? ownerUsername,
    String? ownerAvatar,
    String? ownerColor,
    int? totalRuns,
    double? totalKm,
    int? daysActive,
    String? polygonWkt,
    bool? isOwner,
  }) {
    return TerritoryDetailResponse(
      id: id ?? this.id,
      name: name ?? this.name,
      areaKm2: areaKm2 ?? this.areaKm2,
      perimeterKm: perimeterKm ?? this.perimeterKm,
      claimedOn: claimedOn ?? this.claimedOn,
      ownerId: ownerId ?? this.ownerId,
      ownerUsername: ownerUsername ?? this.ownerUsername,
      ownerAvatar: ownerAvatar ?? this.ownerAvatar,
      ownerColor: ownerColor ?? this.ownerColor,
      totalRuns: totalRuns ?? this.totalRuns,
      totalKm: totalKm ?? this.totalKm,
      daysActive: daysActive ?? this.daysActive,
      polygonWkt: polygonWkt ?? this.polygonWkt,
      isOwner: isOwner ?? this.isOwner,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TerritoryDetailResponse &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          areaKm2 == other.areaKm2 &&
          perimeterKm == other.perimeterKm &&
          claimedOn == other.claimedOn &&
          ownerId == other.ownerId &&
          ownerUsername == other.ownerUsername &&
          ownerAvatar == other.ownerAvatar &&
          ownerColor == other.ownerColor &&
          totalRuns == other.totalRuns &&
          totalKm == other.totalKm &&
          daysActive == other.daysActive &&
          polygonWkt == other.polygonWkt &&
          isOwner == other.isOwner;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      areaKm2.hashCode ^
      perimeterKm.hashCode ^
      claimedOn.hashCode ^
      ownerId.hashCode ^
      ownerUsername.hashCode ^
      ownerAvatar.hashCode ^
      ownerColor.hashCode ^
      totalRuns.hashCode ^
      totalKm.hashCode ^
      daysActive.hashCode ^
      polygonWkt.hashCode ^
      isOwner.hashCode;
}
