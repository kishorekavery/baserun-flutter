class BaseItem {
  final int id;
  final String userId;
  final String status;
  final double area;
  final double perimeter;
  final String polygonWkt;
  final String createdAt;

  const BaseItem({
    required this.id,
    required this.userId,
    required this.status,
    required this.area,
    required this.perimeter,
    required this.polygonWkt,
    required this.createdAt,
  });

  factory BaseItem.fromJson(Map<String, dynamic> json) {
    return BaseItem(
      id: json['id'] as int? ?? 0,
      userId: json['user_id']?.toString() ?? '',
      status: json['status'] as String? ?? 'active',
      area: (json['area'] as num?)?.toDouble() ?? 0.0,
      perimeter: (json['perimeter'] as num?)?.toDouble() ?? 0.0,
      polygonWkt: json['polygon_wkt'] as String? ?? '',
      createdAt: json['created_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'status': status,
        'area': area,
        'perimeter': perimeter,
        'polygon_wkt': polygonWkt,
        'created_at': createdAt,
      };

  BaseItem copyWith({
    int? id,
    String? userId,
    String? status,
    double? area,
    double? perimeter,
    String? polygonWkt,
    String? createdAt,
  }) {
    return BaseItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      status: status ?? this.status,
      area: area ?? this.area,
      perimeter: perimeter ?? this.perimeter,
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
          status == other.status &&
          area == other.area &&
          perimeter == other.perimeter &&
          polygonWkt == other.polygonWkt &&
          createdAt == other.createdAt;

  @override
  int get hashCode =>
      id.hashCode ^
      userId.hashCode ^
      status.hashCode ^
      area.hashCode ^
      perimeter.hashCode ^
      polygonWkt.hashCode ^
      createdAt.hashCode;
}
