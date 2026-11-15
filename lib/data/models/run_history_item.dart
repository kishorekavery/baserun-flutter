class RunHistoryItem {
  final int id;
  final String activityId;
  final String title;
  final String date;
  final double distanceKm;
  final String duration;
  final int? durationSeconds;
  final String pace;
  final int calories;
  final String status;
  final bool isClaimed;
  final String? badge;

  const RunHistoryItem({
    required this.id,
    required this.activityId,
    required this.title,
    required this.date,
    required this.distanceKm,
    required this.duration,
    this.durationSeconds,
    required this.pace,
    required this.calories,
    required this.status,
    this.isClaimed = false,
    this.badge,
  });

  factory RunHistoryItem.fromJson(Map<String, dynamic> json) {
    return RunHistoryItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      activityId: json['activity_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      date: json['date'] as String? ?? '',
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0.0,
      duration: json['duration'] as String? ?? '',
      durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
      pace: json['pace'] as String? ?? '',
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? '',
      isClaimed: json['is_claimed'] as bool? ?? false,
      badge: json['badge'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'activity_id': activityId,
        'title': title,
        'date': date,
        'distance_km': distanceKm,
        'duration': duration,
        if (durationSeconds != null) 'duration_seconds': durationSeconds,
        'pace': pace,
        'calories': calories,
        'status': status,
        'is_claimed': isClaimed,
        if (badge != null) 'badge': badge,
      };

  RunHistoryItem copyWith({
    int? id,
    String? activityId,
    String? title,
    String? date,
    double? distanceKm,
    String? duration,
    int? durationSeconds,
    String? pace,
    int? calories,
    String? status,
    bool? isClaimed,
    String? badge,
  }) {
    return RunHistoryItem(
      id: id ?? this.id,
      activityId: activityId ?? this.activityId,
      title: title ?? this.title,
      date: date ?? this.date,
      distanceKm: distanceKm ?? this.distanceKm,
      duration: duration ?? this.duration,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      pace: pace ?? this.pace,
      calories: calories ?? this.calories,
      status: status ?? this.status,
      isClaimed: isClaimed ?? this.isClaimed,
      badge: badge ?? this.badge,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RunHistoryItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          activityId == other.activityId &&
          title == other.title &&
          date == other.date &&
          distanceKm == other.distanceKm &&
          duration == other.duration &&
          durationSeconds == other.durationSeconds &&
          pace == other.pace &&
          calories == other.calories &&
          status == other.status &&
          isClaimed == other.isClaimed &&
          badge == other.badge;

  @override
  int get hashCode =>
      id.hashCode ^
      activityId.hashCode ^
      title.hashCode ^
      date.hashCode ^
      distanceKm.hashCode ^
      duration.hashCode ^
      durationSeconds.hashCode ^
      pace.hashCode ^
      calories.hashCode ^
      status.hashCode ^
      isClaimed.hashCode ^
      badge.hashCode;
}
