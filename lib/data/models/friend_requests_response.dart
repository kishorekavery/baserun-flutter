import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/friend_request_item.dart';

class FriendRequestsResponse {
  final List<FriendRequestItem> incoming;
  final List<FriendRequestItem> outgoing;

  const FriendRequestsResponse({
    this.incoming = const [],
    this.outgoing = const [],
  });

  factory FriendRequestsResponse.fromJson(Map<String, dynamic> json) {
    return FriendRequestsResponse(
      incoming: (json['incoming'] as List?)
              ?.map(
                  (e) => FriendRequestItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      outgoing: (json['outgoing'] as List?)
              ?.map(
                  (e) => FriendRequestItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'incoming': incoming.map((e) => e.toJson()).toList(),
        'outgoing': outgoing.map((e) => e.toJson()).toList(),
      };

  FriendRequestsResponse copyWith({
    List<FriendRequestItem>? incoming,
    List<FriendRequestItem>? outgoing,
  }) {
    return FriendRequestsResponse(
      incoming: incoming ?? this.incoming,
      outgoing: outgoing ?? this.outgoing,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FriendRequestsResponse &&
          runtimeType == other.runtimeType &&
          listEquals(incoming, other.incoming) &&
          listEquals(outgoing, other.outgoing);

  @override
  int get hashCode => Object.hashAll(incoming) ^ Object.hashAll(outgoing);
}
