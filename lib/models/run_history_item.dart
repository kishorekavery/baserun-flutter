class RunHistoryItem {
  final int id;
  final String activityId;
  final String title;
  final String date;
  final double distanceKm;
  final String duration;
  final String pace;
  final int calories;
  final String status;

  const RunHistoryItem({
    required this.id,
    required this.activityId,
    required this.title,
    required this.date,
    required this.distanceKm,
    required this.duration,
    required this.pace,
    required this.calories,
    required this.status,
  });

  factory RunHistoryItem.fromJson(Map<String, dynamic> json) {
    return RunHistoryItem(
      id: json['id'] as int? ?? 0,
      activityId: json['activity_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      date: json['date'] as String? ?? '',
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0.0,
      duration: json['duration'] as String? ?? '',
      pace: json['pace'] as String? ?? '',
      calories: json['calories'] as int? ?? 0,
      status: json['status'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'activity_id': activityId,
        'title': title,
        'date': date,
        'distance_km': distanceKm,
        'duration': duration,
        'pace': pace,
        'calories': calories,
        'status': status,
      };

  RunHistoryItem copyWith({
    int? id,
    String? activityId,
    String? title,
    String? date,
    double? distanceKm,
    String? duration,
    String? pace,
    int? calories,
    String? status,
  }) {
    return RunHistoryItem(
      id: id ?? this.id,
      activityId: activityId ?? this.activityId,
      title: title ?? this.title,
      date: date ?? this.date,
      distanceKm: distanceKm ?? this.distanceKm,
      duration: duration ?? this.duration,
      pace: pace ?? this.pace,
      calories: calories ?? this.calories,
      status: status ?? this.status,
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
          pace == other.pace &&
          calories == other.calories &&
          status == other.status;

  @override
  int get hashCode =>
      id.hashCode ^
      activityId.hashCode ^
      title.hashCode ^
      date.hashCode ^
      distanceKm.hashCode ^
      duration.hashCode ^
      pace.hashCode ^
      calories.hashCode ^
      status.hashCode;
}
