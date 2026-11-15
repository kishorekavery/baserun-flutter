import 'package:run_to_claim/data/models/runner_summary.dart';

class FriendRequestItem {
  final int id;
  final String direction;
  final String status;
  final RunnerSummary user;
  final String createdAt;

  const FriendRequestItem({
    required this.id,
    required this.direction,
    required this.status,
    required this.user,
    required this.createdAt,
  });

  factory FriendRequestItem.fromJson(Map<String, dynamic> json) {
    return FriendRequestItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      direction: json['direction'] as String? ?? 'incoming',
      status: json['status'] as String? ?? 'pending',
      user: RunnerSummary.fromJson(
          json['user'] as Map<String, dynamic>? ?? const {}),
      createdAt: json['created_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'direction': direction,
        'status': status,
        'user': user.toJson(),
        'created_at': createdAt,
      };

  FriendRequestItem copyWith({
    int? id,
    String? direction,
    String? status,
    RunnerSummary? user,
    String? createdAt,
  }) {
    return FriendRequestItem(
      id: id ?? this.id,
      direction: direction ?? this.direction,
      status: status ?? this.status,
      user: user ?? this.user,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FriendRequestItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          direction == other.direction &&
          status == other.status &&
          user == other.user &&
          createdAt == other.createdAt;

  @override
  int get hashCode =>
      id.hashCode ^
      direction.hashCode ^
      status.hashCode ^
      user.hashCode ^
      createdAt.hashCode;
}
