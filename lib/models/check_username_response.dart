class CheckUsernameResponse {
  final String username;
  final bool available;
  final String message;

  const CheckUsernameResponse({
    required this.username,
    required this.available,
    required this.message,
  });

  factory CheckUsernameResponse.fromJson(Map<String, dynamic> json) {
    return CheckUsernameResponse(
      username: json['username'] as String? ?? '',
      available: json['available'] as bool? ?? false,
      message: json['message'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'username': username,
        'available': available,
        'message': message,
      };

  CheckUsernameResponse copyWith({
    String? username,
    bool? available,
    String? message,
  }) {
    return CheckUsernameResponse(
      username: username ?? this.username,
      available: available ?? this.available,
      message: message ?? this.message,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CheckUsernameResponse &&
          runtimeType == other.runtimeType &&
          username == other.username &&
          available == other.available &&
          message == other.message;

  @override
  int get hashCode => username.hashCode ^ available.hashCode ^ message.hashCode;
}
