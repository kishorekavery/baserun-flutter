class RunnerSummary {
  final int userId;
  final String username;
  final String? firstName;
  final String? lastName;
  final String? avatarUrl;
  final String territoryColor;
  final String? clubName;
  final double? totalKm;
  final int? basesHeld;
  final String friendshipStatus;
  final int? requestId;
  final String? friendsSince;

  const RunnerSummary({
    required this.userId,
    required this.username,
    this.firstName,
    this.lastName,
    this.avatarUrl,
    this.territoryColor = '#00E5FF',
    this.clubName,
    this.totalKm,
    this.basesHeld,
    this.friendshipStatus = 'none',
    this.requestId,
    this.friendsSince,
  });

  /// Values of [friendshipStatus], relative to the signed-in runner.
  static const none = 'none';
  static const friends = 'friends';
  static const outgoingPending = 'outgoing_pending';
  static const incomingPending = 'incoming_pending';
  static const self = 'self';

  String get displayName {
    final full = [firstName ?? '', lastName ?? ''].join(' ').trim();
    return full.isNotEmpty ? full : username;
  }

  factory RunnerSummary.fromJson(Map<String, dynamic> json) {
    return RunnerSummary(
      userId: ((json['user_id'] ?? json['id']) as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? '',
      firstName: json['first_name'] as String?,
      lastName: json['last_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      territoryColor: json['territory_color'] as String? ?? '#00E5FF',
      clubName: json['club_name'] as String?,
      totalKm: (json['total_km'] as num?)?.toDouble(),
      basesHeld: (json['bases_held'] as num?)?.toInt(),
      friendshipStatus: json['friendship_status'] as String? ?? 'none',
      requestId: (json['request_id'] as num?)?.toInt(),
      friendsSince: json['friends_since'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'username': username,
        if (firstName != null) 'first_name': firstName,
        if (lastName != null) 'last_name': lastName,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
        'territory_color': territoryColor,
        if (clubName != null) 'club_name': clubName,
        if (totalKm != null) 'total_km': totalKm,
        if (basesHeld != null) 'bases_held': basesHeld,
        'friendship_status': friendshipStatus,
        if (requestId != null) 'request_id': requestId,
        if (friendsSince != null) 'friends_since': friendsSince,
      };

  RunnerSummary copyWith({
    int? userId,
    String? username,
    String? firstName,
    String? lastName,
    String? avatarUrl,
    String? territoryColor,
    String? clubName,
    double? totalKm,
    int? basesHeld,
    String? friendshipStatus,
    int? requestId,
    String? friendsSince,
  }) {
    return RunnerSummary(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      territoryColor: territoryColor ?? this.territoryColor,
      clubName: clubName ?? this.clubName,
      totalKm: totalKm ?? this.totalKm,
      basesHeld: basesHeld ?? this.basesHeld,
      friendshipStatus: friendshipStatus ?? this.friendshipStatus,
      requestId: requestId ?? this.requestId,
      friendsSince: friendsSince ?? this.friendsSince,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RunnerSummary &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          username == other.username &&
          firstName == other.firstName &&
          lastName == other.lastName &&
          avatarUrl == other.avatarUrl &&
          territoryColor == other.territoryColor &&
          clubName == other.clubName &&
          totalKm == other.totalKm &&
          basesHeld == other.basesHeld &&
          friendshipStatus == other.friendshipStatus &&
          requestId == other.requestId &&
          friendsSince == other.friendsSince;

  @override
  int get hashCode =>
      userId.hashCode ^
      username.hashCode ^
      firstName.hashCode ^
      lastName.hashCode ^
      avatarUrl.hashCode ^
      territoryColor.hashCode ^
      clubName.hashCode ^
      totalKm.hashCode ^
      basesHeld.hashCode ^
      friendshipStatus.hashCode ^
      requestId.hashCode ^
      friendsSince.hashCode;
}
