class StartRunRequest {
  final String? userId;
  final String? title;
  final String? activityId;
  final int? targetTerritoryId;
  final String? routeMode;
  final double? startLatitude;
  final double? startLongitude;
  final String? deviceInfo;

  const StartRunRequest({
    this.userId,
    this.title = 'City Run',
    this.activityId,
    this.targetTerritoryId,
    this.routeMode,
    this.startLatitude,
    this.startLongitude,
    this.deviceInfo,
  });

  factory StartRunRequest.fromJson(Map<String, dynamic> json) {
    return StartRunRequest(
      userId: json['user_id']?.toString(),
      title: json['title'] as String? ?? 'City Run',
      activityId: json['activity_id'] as String?,
      targetTerritoryId: (json['target_territory_id'] as num?)?.toInt(),
      routeMode: json['route_mode'] as String?,
      startLatitude: (json['start_latitude'] as num?)?.toDouble(),
      startLongitude: (json['start_longitude'] as num?)?.toDouble(),
      deviceInfo: json['device_info'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        if (userId != null) 'user_id': userId,
        if (title != null) 'title': title,
        if (activityId != null) 'activity_id': activityId,
        if (targetTerritoryId != null) 'target_territory_id': targetTerritoryId,
        if (routeMode != null) 'route_mode': routeMode,
        if (startLatitude != null) 'start_latitude': startLatitude,
        if (startLongitude != null) 'start_longitude': startLongitude,
        if (deviceInfo != null) 'device_info': deviceInfo,
      };

  StartRunRequest copyWith({
    String? userId,
    String? title,
    String? activityId,
    int? targetTerritoryId,
    String? routeMode,
    double? startLatitude,
    double? startLongitude,
    String? deviceInfo,
  }) {
    return StartRunRequest(
      userId: userId ?? this.userId,
      title: title ?? this.title,
      activityId: activityId ?? this.activityId,
      targetTerritoryId: targetTerritoryId ?? this.targetTerritoryId,
      routeMode: routeMode ?? this.routeMode,
      startLatitude: startLatitude ?? this.startLatitude,
      startLongitude: startLongitude ?? this.startLongitude,
      deviceInfo: deviceInfo ?? this.deviceInfo,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StartRunRequest &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          title == other.title &&
          activityId == other.activityId &&
          targetTerritoryId == other.targetTerritoryId &&
          routeMode == other.routeMode &&
          startLatitude == other.startLatitude &&
          startLongitude == other.startLongitude &&
          deviceInfo == other.deviceInfo;

  @override
  int get hashCode =>
      userId.hashCode ^
      title.hashCode ^
      activityId.hashCode ^
      targetTerritoryId.hashCode ^
      routeMode.hashCode ^
      startLatitude.hashCode ^
      startLongitude.hashCode ^
      deviceInfo.hashCode;
}
