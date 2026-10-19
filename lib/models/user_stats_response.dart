class UserStatsResponse {
  final String userId;
  final int totalBases;
  final double totalAreaSqMeters;
  final double totalPerimeterMeters;

  const UserStatsResponse({
    required this.userId,
    required this.totalBases,
    required this.totalAreaSqMeters,
    required this.totalPerimeterMeters,
  });

  factory UserStatsResponse.fromJson(Map<String, dynamic> json) {
    return UserStatsResponse(
      userId: json['user_id']?.toString() ?? '',
      totalBases: json['total_bases'] as int? ?? 0,
      totalAreaSqMeters: (json['total_area_sq_meters'] as num?)?.toDouble() ?? 0.0,
      totalPerimeterMeters: (json['total_perimeter_meters'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'total_bases': totalBases,
        'total_area_sq_meters': totalAreaSqMeters,
        'total_perimeter_meters': totalPerimeterMeters,
      };

  UserStatsResponse copyWith({
    String? userId,
    int? totalBases,
    double? totalAreaSqMeters,
    double? totalPerimeterMeters,
  }) {
    return UserStatsResponse(
      userId: userId ?? this.userId,
      totalBases: totalBases ?? this.totalBases,
      totalAreaSqMeters: totalAreaSqMeters ?? this.totalAreaSqMeters,
      totalPerimeterMeters: totalPerimeterMeters ?? this.totalPerimeterMeters,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserStatsResponse &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          totalBases == other.totalBases &&
          totalAreaSqMeters == other.totalAreaSqMeters &&
          totalPerimeterMeters == other.totalPerimeterMeters;

  @override
  int get hashCode =>
      userId.hashCode ^
      totalBases.hashCode ^
      totalAreaSqMeters.hashCode ^
      totalPerimeterMeters.hashCode;
}
