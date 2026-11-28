class TelemetryResponse {
  final String status;
  final String message;
  final int savedPoints;
  final int totalReceived;
  final double? totalDistanceKm;
  final bool? isLoopClosed;

  const TelemetryResponse({
    required this.status,
    required this.message,
    required this.savedPoints,
    required this.totalReceived,
    this.totalDistanceKm,
    this.isLoopClosed,
  });

  factory TelemetryResponse.fromJson(Map<String, dynamic> json) {
    return TelemetryResponse(
      status: json['status'] as String? ?? '',
      message: json['message'] as String? ?? '',
      savedPoints: (json['saved_points'] as num?)?.toInt() ?? 0,
      totalReceived: (json['total_received'] as num?)?.toInt() ?? 0,
      totalDistanceKm: (json['total_distance_km'] as num?)?.toDouble(),
      isLoopClosed: json['is_loop_closed'] as bool?,
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'message': message,
        'saved_points': savedPoints,
        'total_received': totalReceived,
        if (totalDistanceKm != null) 'total_distance_km': totalDistanceKm,
        if (isLoopClosed != null) 'is_loop_closed': isLoopClosed,
      };

  TelemetryResponse copyWith({
    String? status,
    String? message,
    int? savedPoints,
    int? totalReceived,
    double? totalDistanceKm,
    bool? isLoopClosed,
  }) {
    return TelemetryResponse(
      status: status ?? this.status,
      message: message ?? this.message,
      savedPoints: savedPoints ?? this.savedPoints,
      totalReceived: totalReceived ?? this.totalReceived,
      totalDistanceKm: totalDistanceKm ?? this.totalDistanceKm,
      isLoopClosed: isLoopClosed ?? this.isLoopClosed,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TelemetryResponse &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          message == other.message &&
          savedPoints == other.savedPoints &&
          totalReceived == other.totalReceived &&
          totalDistanceKm == other.totalDistanceKm &&
          isLoopClosed == other.isLoopClosed;

  @override
  int get hashCode =>
      status.hashCode ^
      message.hashCode ^
      savedPoints.hashCode ^
      totalReceived.hashCode ^
      totalDistanceKm.hashCode ^
      isLoopClosed.hashCode;
}
