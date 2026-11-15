class TerritoryDetailResponse {
  final int id;
  final String name;
  final String status;
  final double areaKm2;
  final double perimeterKm;
  final String claimedOn;
  final String? heldSince;
  final String ownerId;
  final String ownerUsername;
  final String ownerAvatar;
  final String ownerColor;
  final int? clubId;
  final String? clubName;
  final String? clubColor;
  final String? recordPace;
  final int? recordPaceSeconds;
  final int? defenseLevel;
  final int? timesDefended;
  final int? timesChallenged;
  final int totalRuns;
  final double totalKm;
  final int daysActive;
  final String polygonWkt;
  final bool isOwner;
  final bool? canChallenge;

  const TerritoryDetailResponse({
    required this.id,
    required this.name,
    this.status = 'active',
    required this.areaKm2,
    required this.perimeterKm,
    required this.claimedOn,
    this.heldSince,
    required this.ownerId,
    required this.ownerUsername,
    required this.ownerAvatar,
    required this.ownerColor,
    this.clubId,
    this.clubName,
    this.clubColor,
    this.recordPace,
    this.recordPaceSeconds,
    this.defenseLevel,
    this.timesDefended,
    this.timesChallenged,
    required this.totalRuns,
    required this.totalKm,
    required this.daysActive,
    required this.polygonWkt,
    required this.isOwner,
    this.canChallenge,
  });

  factory TerritoryDetailResponse.fromJson(Map<String, dynamic> json) {
    return TerritoryDetailResponse(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      status: json['status'] as String? ?? 'active',
      areaKm2: (json['area_km2'] as num?)?.toDouble() ?? 0.0,
      perimeterKm: (json['perimeter_km'] as num?)?.toDouble() ?? 0.0,
      claimedOn: json['claimed_on'] as String? ?? '',
      heldSince: json['held_since'] as String?,
      ownerId: json['owner_id']?.toString() ?? '',
      ownerUsername: json['owner_username'] as String? ?? '',
      ownerAvatar: json['owner_avatar'] as String? ?? '',
      ownerColor: json['owner_color'] as String? ?? '#00E5FF',
      clubId: (json['club_id'] as num?)?.toInt(),
      clubName: json['club_name'] as String?,
      clubColor: json['club_color'] as String?,
      recordPace: json['record_pace'] as String?,
      recordPaceSeconds: (json['record_pace_seconds'] as num?)?.toInt(),
      defenseLevel: (json['defense_level'] as num?)?.toInt(),
      timesDefended: (json['times_defended'] as num?)?.toInt(),
      timesChallenged: (json['times_challenged'] as num?)?.toInt(),
      totalRuns: (json['total_runs'] as num?)?.toInt() ?? 0,
      totalKm: (json['total_km'] as num?)?.toDouble() ?? 0.0,
      daysActive: (json['days_active'] as num?)?.toInt() ?? 0,
      polygonWkt: json['polygon_wkt'] as String? ?? '',
      isOwner: json['is_owner'] as bool? ?? false,
      canChallenge: json['can_challenge'] as bool?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'status': status,
        'area_km2': areaKm2,
        'perimeter_km': perimeterKm,
        'claimed_on': claimedOn,
        if (heldSince != null) 'held_since': heldSince,
        'owner_id': ownerId,
        'owner_username': ownerUsername,
        'owner_avatar': ownerAvatar,
        'owner_color': ownerColor,
        if (clubId != null) 'club_id': clubId,
        if (clubName != null) 'club_name': clubName,
        if (clubColor != null) 'club_color': clubColor,
        if (recordPace != null) 'record_pace': recordPace,
        if (recordPaceSeconds != null) 'record_pace_seconds': recordPaceSeconds,
        if (defenseLevel != null) 'defense_level': defenseLevel,
        if (timesDefended != null) 'times_defended': timesDefended,
        if (timesChallenged != null) 'times_challenged': timesChallenged,
        'total_runs': totalRuns,
        'total_km': totalKm,
        'days_active': daysActive,
        'polygon_wkt': polygonWkt,
        'is_owner': isOwner,
        if (canChallenge != null) 'can_challenge': canChallenge,
      };

  TerritoryDetailResponse copyWith({
    int? id,
    String? name,
    String? status,
    double? areaKm2,
    double? perimeterKm,
    String? claimedOn,
    String? heldSince,
    String? ownerId,
    String? ownerUsername,
    String? ownerAvatar,
    String? ownerColor,
    int? clubId,
    String? clubName,
    String? clubColor,
    String? recordPace,
    int? recordPaceSeconds,
    int? defenseLevel,
    int? timesDefended,
    int? timesChallenged,
    int? totalRuns,
    double? totalKm,
    int? daysActive,
    String? polygonWkt,
    bool? isOwner,
    bool? canChallenge,
  }) {
    return TerritoryDetailResponse(
      id: id ?? this.id,
      name: name ?? this.name,
      status: status ?? this.status,
      areaKm2: areaKm2 ?? this.areaKm2,
      perimeterKm: perimeterKm ?? this.perimeterKm,
      claimedOn: claimedOn ?? this.claimedOn,
      heldSince: heldSince ?? this.heldSince,
      ownerId: ownerId ?? this.ownerId,
      ownerUsername: ownerUsername ?? this.ownerUsername,
      ownerAvatar: ownerAvatar ?? this.ownerAvatar,
      ownerColor: ownerColor ?? this.ownerColor,
      clubId: clubId ?? this.clubId,
      clubName: clubName ?? this.clubName,
      clubColor: clubColor ?? this.clubColor,
      recordPace: recordPace ?? this.recordPace,
      recordPaceSeconds: recordPaceSeconds ?? this.recordPaceSeconds,
      defenseLevel: defenseLevel ?? this.defenseLevel,
      timesDefended: timesDefended ?? this.timesDefended,
      timesChallenged: timesChallenged ?? this.timesChallenged,
      totalRuns: totalRuns ?? this.totalRuns,
      totalKm: totalKm ?? this.totalKm,
      daysActive: daysActive ?? this.daysActive,
      polygonWkt: polygonWkt ?? this.polygonWkt,
      isOwner: isOwner ?? this.isOwner,
      canChallenge: canChallenge ?? this.canChallenge,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TerritoryDetailResponse &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          status == other.status &&
          areaKm2 == other.areaKm2 &&
          perimeterKm == other.perimeterKm &&
          claimedOn == other.claimedOn &&
          heldSince == other.heldSince &&
          ownerId == other.ownerId &&
          ownerUsername == other.ownerUsername &&
          ownerAvatar == other.ownerAvatar &&
          ownerColor == other.ownerColor &&
          clubId == other.clubId &&
          clubName == other.clubName &&
          clubColor == other.clubColor &&
          recordPace == other.recordPace &&
          recordPaceSeconds == other.recordPaceSeconds &&
          defenseLevel == other.defenseLevel &&
          timesDefended == other.timesDefended &&
          timesChallenged == other.timesChallenged &&
          totalRuns == other.totalRuns &&
          totalKm == other.totalKm &&
          daysActive == other.daysActive &&
          polygonWkt == other.polygonWkt &&
          isOwner == other.isOwner &&
          canChallenge == other.canChallenge;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      status.hashCode ^
      areaKm2.hashCode ^
      perimeterKm.hashCode ^
      claimedOn.hashCode ^
      heldSince.hashCode ^
      ownerId.hashCode ^
      ownerUsername.hashCode ^
      ownerAvatar.hashCode ^
      ownerColor.hashCode ^
      clubId.hashCode ^
      clubName.hashCode ^
      clubColor.hashCode ^
      recordPace.hashCode ^
      recordPaceSeconds.hashCode ^
      defenseLevel.hashCode ^
      timesDefended.hashCode ^
      timesChallenged.hashCode ^
      totalRuns.hashCode ^
      totalKm.hashCode ^
      daysActive.hashCode ^
      polygonWkt.hashCode ^
      isOwner.hashCode ^
      canChallenge.hashCode;
}
