class ClubItem {
  final int id;
  final String name;
  final String? tagline;
  final String description;
  final String avatarUrl;
  final String color;
  final int memberCount;
  final int territoryCount;
  final double? totalAreaKm2;
  final double totalKm;
  final bool isJoined;

  const ClubItem({
    required this.id,
    required this.name,
    this.tagline,
    required this.description,
    required this.avatarUrl,
    required this.color,
    required this.memberCount,
    required this.territoryCount,
    this.totalAreaKm2,
    required this.totalKm,
    this.isJoined = false,
  });

  factory ClubItem.fromJson(Map<String, dynamic> json) {
    return ClubItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      tagline: json['tagline'] as String?,
      description: json['description'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String? ?? '',
      color: json['color'] as String? ?? '#E91E63',
      memberCount: (json['member_count'] as num?)?.toInt() ?? 0,
      territoryCount: (json['territory_count'] as num?)?.toInt() ?? 0,
      totalAreaKm2: (json['total_area_km2'] as num?)?.toDouble(),
      totalKm: (json['total_km'] as num?)?.toDouble() ?? 0.0,
      isJoined: json['is_joined'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (tagline != null) 'tagline': tagline,
        'description': description,
        'avatar_url': avatarUrl,
        'color': color,
        'member_count': memberCount,
        'territory_count': territoryCount,
        if (totalAreaKm2 != null) 'total_area_km2': totalAreaKm2,
        'total_km': totalKm,
        'is_joined': isJoined,
      };

  ClubItem copyWith({
    int? id,
    String? name,
    String? tagline,
    String? description,
    String? avatarUrl,
    String? color,
    int? memberCount,
    int? territoryCount,
    double? totalAreaKm2,
    double? totalKm,
    bool? isJoined,
  }) {
    return ClubItem(
      id: id ?? this.id,
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      description: description ?? this.description,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      color: color ?? this.color,
      memberCount: memberCount ?? this.memberCount,
      territoryCount: territoryCount ?? this.territoryCount,
      totalAreaKm2: totalAreaKm2 ?? this.totalAreaKm2,
      totalKm: totalKm ?? this.totalKm,
      isJoined: isJoined ?? this.isJoined,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClubItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          tagline == other.tagline &&
          description == other.description &&
          avatarUrl == other.avatarUrl &&
          color == other.color &&
          memberCount == other.memberCount &&
          territoryCount == other.territoryCount &&
          totalAreaKm2 == other.totalAreaKm2 &&
          totalKm == other.totalKm &&
          isJoined == other.isJoined;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      tagline.hashCode ^
      description.hashCode ^
      avatarUrl.hashCode ^
      color.hashCode ^
      memberCount.hashCode ^
      territoryCount.hashCode ^
      totalAreaKm2.hashCode ^
      totalKm.hashCode ^
      isJoined.hashCode;
}
