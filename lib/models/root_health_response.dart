class RootHealthResponse {
  final String status;
  final String message;

  const RootHealthResponse({
    required this.status,
    required this.message,
  });

  factory RootHealthResponse.fromJson(Map<String, dynamic> json) {
    return RootHealthResponse(
      status: json['status'] as String? ?? 'ok',
      message: json['message'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'message': message,
      };

  RootHealthResponse copyWith({
    String? status,
    String? message,
  }) {
    return RootHealthResponse(
      status: status ?? this.status,
      message: message ?? this.message,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RootHealthResponse &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          message == other.message;

  @override
  int get hashCode => status.hashCode ^ message.hashCode;
}
