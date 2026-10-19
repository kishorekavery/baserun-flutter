class RunControlResponse {
  final String activityId;
  final String status;
  final String message;

  const RunControlResponse({
    required this.activityId,
    required this.status,
    required this.message,
  });

  factory RunControlResponse.fromJson(Map<String, dynamic> json) {
    return RunControlResponse(
      activityId: json['activity_id'] as String? ?? '',
      status: json['status'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'activity_id': activityId,
        'status': status,
        'message': message,
      };

  RunControlResponse copyWith({
    String? activityId,
    String? status,
    String? message,
  }) {
    return RunControlResponse(
      activityId: activityId ?? this.activityId,
      status: status ?? this.status,
      message: message ?? this.message,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RunControlResponse &&
          runtimeType == other.runtimeType &&
          activityId == other.activityId &&
          status == other.status &&
          message == other.message;

  @override
  int get hashCode => activityId.hashCode ^ status.hashCode ^ message.hashCode;
}
