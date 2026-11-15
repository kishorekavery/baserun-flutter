import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/app_notification.dart';

class NotificationsResponse {
  final int unreadCount;
  final String? nextCursor;
  final List<AppNotification> notifications;

  const NotificationsResponse({
    required this.unreadCount,
    this.nextCursor,
    this.notifications = const [],
  });

  factory NotificationsResponse.fromJson(Map<String, dynamic> json) {
    return NotificationsResponse(
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      nextCursor: json['next_cursor'] as String?,
      notifications: (json['notifications'] as List?)
              ?.map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'unread_count': unreadCount,
        if (nextCursor != null) 'next_cursor': nextCursor,
        'notifications': notifications.map((e) => e.toJson()).toList(),
      };

  NotificationsResponse copyWith({
    int? unreadCount,
    String? nextCursor,
    List<AppNotification>? notifications,
  }) {
    return NotificationsResponse(
      unreadCount: unreadCount ?? this.unreadCount,
      nextCursor: nextCursor ?? this.nextCursor,
      notifications: notifications ?? this.notifications,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationsResponse &&
          runtimeType == other.runtimeType &&
          unreadCount == other.unreadCount &&
          nextCursor == other.nextCursor &&
          listEquals(notifications, other.notifications);

  @override
  int get hashCode =>
      unreadCount.hashCode ^
      nextCursor.hashCode ^
      Object.hashAll(notifications);
}
