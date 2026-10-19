class ClaimBaseResponse {
  final String status;
  final String message;
  final int? baseId;
  final double? area;
  final double? perimeter;
  final String? polygonWkt;

  const ClaimBaseResponse({
    required this.status,
    required this.message,
    this.baseId,
    this.area,
    this.perimeter,
    this.polygonWkt,
  });

  factory ClaimBaseResponse.fromJson(Map<String, dynamic> json) {
    return ClaimBaseResponse(
      status: json['status'] as String? ?? '',
      message: json['message'] as String? ?? '',
      baseId: json['base_id'] as int?,
      area: (json['area'] as num?)?.toDouble(),
      perimeter: (json['perimeter'] as num?)?.toDouble(),
      polygonWkt: json['polygon_wkt'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'message': message,
        if (baseId != null) 'base_id': baseId,
        if (area != null) 'area': area,
        if (perimeter != null) 'perimeter': perimeter,
        if (polygonWkt != null) 'polygon_wkt': polygonWkt,
      };

  ClaimBaseResponse copyWith({
    String? status,
    String? message,
    int? baseId,
    double? area,
    double? perimeter,
    String? polygonWkt,
  }) {
    return ClaimBaseResponse(
      status: status ?? this.status,
      message: message ?? this.message,
      baseId: baseId ?? this.baseId,
      area: area ?? this.area,
      perimeter: perimeter ?? this.perimeter,
      polygonWkt: polygonWkt ?? this.polygonWkt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClaimBaseResponse &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          message == other.message &&
          baseId == other.baseId &&
          area == other.area &&
          perimeter == other.perimeter &&
          polygonWkt == other.polygonWkt;

  @override
  int get hashCode =>
      status.hashCode ^
      message.hashCode ^
      baseId.hashCode ^
      area.hashCode ^
      perimeter.hashCode ^
      polygonWkt.hashCode;
}
