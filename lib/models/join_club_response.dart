class JoinClubResponse {
  final String status;
  final String message;

  const JoinClubResponse({
    required this.status,
    required this.message,
  });

  factory JoinClubResponse.fromJson(Map<String, dynamic> json) {
    return JoinClubResponse(
      status: json['status'] as String? ?? 'success',
      message: json['message'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'message': message,
      };

  JoinClubResponse copyWith({
    String? status,
    String? message,
  }) {
    return JoinClubResponse(
      status: status ?? this.status,
      message: message ?? this.message,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JoinClubResponse &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          message == other.message;

  @override
  int get hashCode => status.hashCode ^ message.hashCode;
}
