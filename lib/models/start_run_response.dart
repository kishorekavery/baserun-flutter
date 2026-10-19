class StartRunResponse {
  final String activityId;
  final String userId;
  final String title;
  final String status;
  final String startTime;
  final String message;

  const StartRunResponse({
    required this.activityId,
    required this.userId,
    required this.title,
    required this.status,
    required this.startTime,
    required this.message,
  });

  factory StartRunResponse.fromJson(Map<String, dynamic> json) {
    return StartRunResponse(
      activityId: json['activity_id'] as String? ?? '',
      userId: json['user_id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
      startTime: json['start_time'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'activity_id': activityId,
        'user_id': userId,
        'title': title,
        'status': status,
        'start_time': startTime,
        'message': message,
      };

  StartRunResponse copyWith({
    String? activityId,
    String? userId,
    String? title,
    String? status,
    String? startTime,
    String? message,
  }) {
    return StartRunResponse(
      activityId: activityId ?? this.activityId,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      status: status ?? this.status,
      startTime: startTime ?? this.startTime,
      message: message ?? this.message,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StartRunResponse &&
          runtimeType == other.runtimeType &&
          activityId == other.activityId &&
          userId == other.userId &&
          title == other.title &&
          status == other.status &&
          startTime == other.startTime &&
          message == other.message;

  @override
  int get hashCode =>
      activityId.hashCode ^
      userId.hashCode ^
      title.hashCode ^
      status.hashCode ^
      startTime.hashCode ^
      message.hashCode;
}
