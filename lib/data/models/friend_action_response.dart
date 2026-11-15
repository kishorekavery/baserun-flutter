class FriendActionResponse {
  final String status;
  final String message;
  final String? friendshipStatus;
  final int? requestId;

  const FriendActionResponse({
    required this.status,
    required this.message,
    this.friendshipStatus,
    this.requestId,
  });

  factory FriendActionResponse.fromJson(Map<String, dynamic> json) {
    return FriendActionResponse(
      status: json['status'] as String? ?? 'success',
      message: json['message'] as String? ?? '',
      friendshipStatus: json['friendship_status'] as String?,
      requestId: (json['request_id'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'message': message,
        if (friendshipStatus != null) 'friendship_status': friendshipStatus,
        if (requestId != null) 'request_id': requestId,
      };

  FriendActionResponse copyWith({
    String? status,
    String? message,
    String? friendshipStatus,
    int? requestId,
  }) {
    return FriendActionResponse(
      status: status ?? this.status,
      message: message ?? this.message,
      friendshipStatus: friendshipStatus ?? this.friendshipStatus,
      requestId: requestId ?? this.requestId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FriendActionResponse &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          message == other.message &&
          friendshipStatus == other.friendshipStatus &&
          requestId == other.requestId;

  @override
  int get hashCode =>
      status.hashCode ^
      message.hashCode ^
      friendshipStatus.hashCode ^
      requestId.hashCode;
}
