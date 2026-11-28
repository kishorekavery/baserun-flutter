class BaseItem {
  final int id;
  final String userId;
  final String? name;
  final int? clubId;
  final String status;
  final double area;
  final double perimeter;
  final double? areaKm2Value;
  final double? perimeterKmValue;
  final String? color;
  final String polygonWkt;
  final String createdAt;

  const BaseItem({
    required this.id,
    required this.userId,
    this.name,
    this.clubId,
    required this.status,
    required this.area,
    required this.perimeter,
    this.areaKm2Value,
    this.perimeterKmValue,
    this.color,
    required this.polygonWkt,
    required this.createdAt,
  });

  /// Area in km²: the new API sends `area_km2`; older builds only `area` (m²).
  double get areaKm2 => areaKm2Value ?? area / 1000000.0;

  /// Perimeter in km (`perimeter` is in meters).
  double get perimeterKm => perimeterKmValue ?? perimeter / 1000.0;

  factory BaseItem.fromJson(Map<String, dynamic> json) {
    return BaseItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: json['user_id']?.toString() ?? '',
      name: json['name'] as String?,
      clubId: (json['club_id'] as num?)?.toInt(),
      status: json['status'] as String? ?? 'active',
      area: (json['area'] as num?)?.toDouble() ?? 0.0,
      perimeter: (json['perimeter'] as num?)?.toDouble() ?? 0.0,
      areaKm2Value: (json['area_km2'] as num?)?.toDouble(),
      perimeterKmValue: (json['perimeter_km'] as num?)?.toDouble(),
      color: (json['owner_color'] ?? json['color']) as String?,
      polygonWkt: json['polygon_wkt'] as String? ?? '',
      createdAt: json['created_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        if (name != null) 'name': name,
        if (clubId != null) 'club_id': clubId,
        'status': status,
        'area': area,
        'perimeter': perimeter,
        if (areaKm2Value != null) 'area_km2': areaKm2Value,
        if (perimeterKmValue != null) 'perimeter_km': perimeterKmValue,
        if (color != null) 'owner_color': color,
        'polygon_wkt': polygonWkt,
        'created_at': createdAt,
      };

  BaseItem copyWith({
    int? id,
    String? userId,
    String? name,
    int? clubId,
    String? status,
    double? area,
    double? perimeter,
    double? areaKm2Value,
    double? perimeterKmValue,
    String? color,
    String? polygonWkt,
    String? createdAt,
  }) {
    return BaseItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      clubId: clubId ?? this.clubId,
      status: status ?? this.status,
      area: area ?? this.area,
      perimeter: perimeter ?? this.perimeter,
      areaKm2Value: areaKm2Value ?? this.areaKm2Value,
      perimeterKmValue: perimeterKmValue ?? this.perimeterKmValue,
      color: color ?? this.color,
      polygonWkt: polygonWkt ?? this.polygonWkt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BaseItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId &&
          name == other.name &&
          clubId == other.clubId &&
          status == other.status &&
          area == other.area &&
          perimeter == other.perimeter &&
          areaKm2Value == other.areaKm2Value &&
          perimeterKmValue == other.perimeterKmValue &&
          color == other.color &&
          polygonWkt == other.polygonWkt &&
          createdAt == other.createdAt;

  @override
  int get hashCode =>
      id.hashCode ^
      userId.hashCode ^
      name.hashCode ^
      clubId.hashCode ^
      status.hashCode ^
      area.hashCode ^
      perimeter.hashCode ^
      areaKm2Value.hashCode ^
      perimeterKmValue.hashCode ^
      color.hashCode ^
      polygonWkt.hashCode ^
      createdAt.hashCode;
}
