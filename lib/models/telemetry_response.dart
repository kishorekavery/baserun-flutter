class TelemetryResponse {
  final String status;
  final String message;
  final int savedPoints;
  final int totalReceived;

  const TelemetryResponse({
    required this.status,
    required this.message,
    required this.savedPoints,
    required this.totalReceived,
  });

  factory TelemetryResponse.fromJson(Map<String, dynamic> json) {
    return TelemetryResponse(
      status: json['status'] as String? ?? '',
      message: json['message'] as String? ?? '',
      savedPoints: json['saved_points'] as int? ?? 0,
      totalReceived: json['total_received'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'message': message,
        'saved_points': savedPoints,
        'total_received': totalReceived,
      };

  TelemetryResponse copyWith({
    String? status,
    String? message,
    int? savedPoints,
    int? totalReceived,
  }) {
    return TelemetryResponse(
      status: status ?? this.status,
      message: message ?? this.message,
      savedPoints: savedPoints ?? this.savedPoints,
      totalReceived: totalReceived ?? this.totalReceived,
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
          totalReceived == other.totalReceived;

  @override
  int get hashCode =>
      status.hashCode ^
      message.hashCode ^
      savedPoints.hashCode ^
      totalReceived.hashCode;
}
