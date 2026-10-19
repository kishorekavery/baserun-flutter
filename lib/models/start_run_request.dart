class StartRunRequest {
  final String userId;
  final String? title;

  const StartRunRequest({
    required this.userId,
    this.title = 'City Run',
  });

  factory StartRunRequest.fromJson(Map<String, dynamic> json) {
    return StartRunRequest(
      userId: json['user_id']?.toString() ?? '',
      title: json['title'] as String? ?? 'City Run',
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'title': title ?? 'City Run',
      };

  StartRunRequest copyWith({
    String? userId,
    String? title,
  }) {
    return StartRunRequest(
      userId: userId ?? this.userId,
      title: title ?? this.title,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StartRunRequest &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          title == other.title;

  @override
  int get hashCode => userId.hashCode ^ title.hashCode;
}
