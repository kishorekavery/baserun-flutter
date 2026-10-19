class ClubLeaderboardMember {
  final int rank;
  final String userId;
  final String username;
  final String avatarUrl;
  final int territories;
  final double totalKm;
  final bool isCurrentUser;

  const ClubLeaderboardMember({
    required this.rank,
    required this.userId,
    required this.username,
    required this.avatarUrl,
    required this.territories,
    required this.totalKm,
    this.isCurrentUser = false,
  });

  factory ClubLeaderboardMember.fromJson(Map<String, dynamic> json) {
    return ClubLeaderboardMember(
      rank: json['rank'] as int? ?? 0,
      userId: json['user_id']?.toString() ?? '',
      username: json['username'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String? ?? '',
      territories: json['territories'] as int? ?? 0,
      totalKm: (json['total_km'] as num?)?.toDouble() ?? 0.0,
      isCurrentUser: json['is_current_user'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'rank': rank,
        'user_id': userId,
        'username': username,
        'avatar_url': avatarUrl,
        'territories': territories,
        'total_km': totalKm,
        'is_current_user': isCurrentUser,
      };

  ClubLeaderboardMember copyWith({
    int? rank,
    String? userId,
    String? username,
    String? avatarUrl,
    int? territories,
    double? totalKm,
    bool? isCurrentUser,
  }) {
    return ClubLeaderboardMember(
      rank: rank ?? this.rank,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      territories: territories ?? this.territories,
      totalKm: totalKm ?? this.totalKm,
      isCurrentUser: isCurrentUser ?? this.isCurrentUser,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClubLeaderboardMember &&
          runtimeType == other.runtimeType &&
          rank == other.rank &&
          userId == other.userId &&
          username == other.username &&
          avatarUrl == other.avatarUrl &&
          territories == other.territories &&
          totalKm == other.totalKm &&
          isCurrentUser == other.isCurrentUser;

  @override
  int get hashCode =>
      rank.hashCode ^
      userId.hashCode ^
      username.hashCode ^
      avatarUrl.hashCode ^
      territories.hashCode ^
      totalKm.hashCode ^
      isCurrentUser.hashCode;
}
