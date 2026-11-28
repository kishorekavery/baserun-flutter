import 'package:run_to_claim/data/models/runner_summary.dart';

class AppNotification {
  final int id;
  final String type;
  final String title;
  final String body;
  final String createdAt;
  final bool read;
  final int? territoryId;
  final int? requestId;
  final int? clubId;
  final RunnerSummary? actor;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
    this.territoryId,
    this.requestId,
    this.clubId,
    this.actor,
  });

  /// Known [type] values (see notifications_api.md). Unknown types still
  /// render with a generic icon so the backend can add new ones safely.
  static const friendRequest = 'friend_request';
  static const friendAccepted = 'friend_accepted';
  static const territoryChallenged = 'territory_challenged';
  static const territoryLost = 'territory_lost';
  static const territoryDefended = 'territory_defended';
  static const badgeEarned = 'badge_earned';
  static const clubJoined = 'club_joined';
  static const system = 'system';

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? 'system',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      createdAt: json['created_at'] as String? ?? '',
      read: json['read'] as bool? ?? (json['read_at'] != null),
      territoryId: ((json['data'] as Map?)?['territory_id'] as num?)?.toInt(),
      requestId: ((json['data'] as Map?)?['request_id'] as num?)?.toInt(),
      clubId: ((json['data'] as Map?)?['club_id'] as num?)?.toInt(),
      actor: json['actor'] is Map<String, dynamic>
          ? RunnerSummary.fromJson(json['actor'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'title': title,
        'body': body,
        'created_at': createdAt,
        'read': read,
        if (territoryId != null) 'territory_id': territoryId,
        if (requestId != null) 'request_id': requestId,
        if (clubId != null) 'club_id': clubId,
        if (actor != null) 'actor': actor!.toJson(),
      };

  AppNotification copyWith({
    int? id,
    String? type,
    String? title,
    String? body,
    String? createdAt,
    bool? read,
    int? territoryId,
    int? requestId,
    int? clubId,
    RunnerSummary? actor,
  }) {
    return AppNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      read: read ?? this.read,
      territoryId: territoryId ?? this.territoryId,
      requestId: requestId ?? this.requestId,
      clubId: clubId ?? this.clubId,
      actor: actor ?? this.actor,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppNotification &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          type == other.type &&
          title == other.title &&
          body == other.body &&
          createdAt == other.createdAt &&
          read == other.read &&
          territoryId == other.territoryId &&
          requestId == other.requestId &&
          clubId == other.clubId &&
          actor == other.actor;

  @override
  int get hashCode =>
      id.hashCode ^
      type.hashCode ^
      title.hashCode ^
      body.hashCode ^
      createdAt.hashCode ^
      read.hashCode ^
      territoryId.hashCode ^
      requestId.hashCode ^
      clubId.hashCode ^
      actor.hashCode;
}
