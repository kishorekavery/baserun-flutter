class AchievementItem {
  final int id;
  final String title;
  final String description;
  final String badgeIcon;
  final String unlockedAt;

  const AchievementItem({
    required this.id,
    required this.title,
    required this.description,
    required this.badgeIcon,
    required this.unlockedAt,
  });

  factory AchievementItem.fromJson(Map<String, dynamic> json) {
    return AchievementItem(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      badgeIcon: json['badge_icon'] as String? ?? 'crown',
      unlockedAt: json['unlocked_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'badge_icon': badgeIcon,
        'unlocked_at': unlockedAt,
      };

  AchievementItem copyWith({
    int? id,
    String? title,
    String? description,
    String? badgeIcon,
    String? unlockedAt,
  }) {
    return AchievementItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      badgeIcon: badgeIcon ?? this.badgeIcon,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AchievementItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          description == other.description &&
          badgeIcon == other.badgeIcon &&
          unlockedAt == other.unlockedAt;

  @override
  int get hashCode =>
      id.hashCode ^
      title.hashCode ^
      description.hashCode ^
      badgeIcon.hashCode ^
      unlockedAt.hashCode;
}
