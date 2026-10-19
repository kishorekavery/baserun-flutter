class NearbyTerritoryItem {
  final int id;
  final String name;
  final String ownerUsername;
  final String color;
  final double areaKm2;
  final double distanceKm;

  const NearbyTerritoryItem({
    required this.id,
    required this.name,
    required this.ownerUsername,
    required this.color,
    required this.areaKm2,
    required this.distanceKm,
  });

  factory NearbyTerritoryItem.fromJson(Map<String, dynamic> json) {
    return NearbyTerritoryItem(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      ownerUsername: json['owner_username'] as String? ?? '',
      color: json['color'] as String? ?? '#00E5FF',
      areaKm2: (json['area_km2'] as num?)?.toDouble() ?? 0.0,
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'owner_username': ownerUsername,
        'color': color,
        'area_km2': areaKm2,
        'distance_km': distanceKm,
      };

  NearbyTerritoryItem copyWith({
    int? id,
    String? name,
    String? ownerUsername,
    String? color,
    double? areaKm2,
    double? distanceKm,
  }) {
    return NearbyTerritoryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      ownerUsername: ownerUsername ?? this.ownerUsername,
      color: color ?? this.color,
      areaKm2: areaKm2 ?? this.areaKm2,
      distanceKm: distanceKm ?? this.distanceKm,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NearbyTerritoryItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          ownerUsername == other.ownerUsername &&
          color == other.color &&
          areaKm2 == other.areaKm2 &&
          distanceKm == other.distanceKm;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      ownerUsername.hashCode ^
      color.hashCode ^
      areaKm2.hashCode ^
      distanceKm.hashCode;
}
