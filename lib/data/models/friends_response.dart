import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/runner_summary.dart';

class FriendsResponse {
  final int total;
  final int incomingPendingCount;
  final List<RunnerSummary> friends;

  const FriendsResponse({
    required this.total,
    required this.incomingPendingCount,
    this.friends = const [],
  });

  factory FriendsResponse.fromJson(Map<String, dynamic> json) {
    return FriendsResponse(
      total: (json['total'] as num?)?.toInt() ?? 0,
      incomingPendingCount:
          (json['incoming_pending_count'] as num?)?.toInt() ?? 0,
      friends: (json['friends'] as List?)
              ?.map((e) => RunnerSummary.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'total': total,
        'incoming_pending_count': incomingPendingCount,
        'friends': friends.map((e) => e.toJson()).toList(),
      };

  FriendsResponse copyWith({
    int? total,
    int? incomingPendingCount,
    List<RunnerSummary>? friends,
  }) {
    return FriendsResponse(
      total: total ?? this.total,
      incomingPendingCount: incomingPendingCount ?? this.incomingPendingCount,
      friends: friends ?? this.friends,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FriendsResponse &&
          runtimeType == other.runtimeType &&
          total == other.total &&
          incomingPendingCount == other.incomingPendingCount &&
          listEquals(friends, other.friends);

  @override
  int get hashCode =>
      total.hashCode ^ incomingPendingCount.hashCode ^ Object.hashAll(friends);
}
