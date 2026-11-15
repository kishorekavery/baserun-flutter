import 'package:flutter/foundation.dart';

class TerritoryClaimedResponse {
  final String status;
  final String message;
  final int territoryId;
  final String territoryName;
  final double areaKm2;
  final double perimeterKm;
  final String ownerUsername;
  final String ownerAvatar;
  final String polygonWkt;
  final int? defenseLevel;
  final String? badgeEarned;
  final List<String> badgesEarned;
  final String shareText;

  const TerritoryClaimedResponse({
    required this.status,
    required this.message,
    required this.territoryId,
    required this.territoryName,
    required this.areaKm2,
    required this.perimeterKm,
    required this.ownerUsername,
    required this.ownerAvatar,
    required this.polygonWkt,
    this.defenseLevel,
    this.badgeEarned,
    this.badgesEarned = const [],
    required this.shareText,
  });

  factory TerritoryClaimedResponse.fromJson(Map<String, dynamic> json) {
    return TerritoryClaimedResponse(
      status: json['status'] as String? ?? '',
      message: json['message'] as String? ?? '',
      territoryId: (json['territory_id'] as num?)?.toInt() ?? 0,
      territoryName: json['territory_name'] as String? ?? '',
      areaKm2: (json['area_km2'] as num?)?.toDouble() ?? 0.0,
      perimeterKm: (json['perimeter_km'] as num?)?.toDouble() ?? 0.0,
      ownerUsername: json['owner_username'] as String? ?? '',
      ownerAvatar: json['owner_avatar'] as String? ?? '',
      polygonWkt: json['polygon_wkt'] as String? ?? '',
      defenseLevel: (json['defense_level'] as num?)?.toInt(),
      badgeEarned: json['badge_earned'] as String?,
      badgesEarned:
          (json['badges_earned'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
      shareText: json['share_text'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'message': message,
        'territory_id': territoryId,
        'territory_name': territoryName,
        'area_km2': areaKm2,
        'perimeter_km': perimeterKm,
        'owner_username': ownerUsername,
        'owner_avatar': ownerAvatar,
        'polygon_wkt': polygonWkt,
        if (defenseLevel != null) 'defense_level': defenseLevel,
        if (badgeEarned != null) 'badge_earned': badgeEarned,
        'badges_earned': badgesEarned,
        'share_text': shareText,
      };

  TerritoryClaimedResponse copyWith({
    String? status,
    String? message,
    int? territoryId,
    String? territoryName,
    double? areaKm2,
    double? perimeterKm,
    String? ownerUsername,
    String? ownerAvatar,
    String? polygonWkt,
    int? defenseLevel,
    String? badgeEarned,
    List<String>? badgesEarned,
    String? shareText,
  }) {
    return TerritoryClaimedResponse(
      status: status ?? this.status,
      message: message ?? this.message,
      territoryId: territoryId ?? this.territoryId,
      territoryName: territoryName ?? this.territoryName,
      areaKm2: areaKm2 ?? this.areaKm2,
      perimeterKm: perimeterKm ?? this.perimeterKm,
      ownerUsername: ownerUsername ?? this.ownerUsername,
      ownerAvatar: ownerAvatar ?? this.ownerAvatar,
      polygonWkt: polygonWkt ?? this.polygonWkt,
      defenseLevel: defenseLevel ?? this.defenseLevel,
      badgeEarned: badgeEarned ?? this.badgeEarned,
      badgesEarned: badgesEarned ?? this.badgesEarned,
      shareText: shareText ?? this.shareText,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TerritoryClaimedResponse &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          message == other.message &&
          territoryId == other.territoryId &&
          territoryName == other.territoryName &&
          areaKm2 == other.areaKm2 &&
          perimeterKm == other.perimeterKm &&
          ownerUsername == other.ownerUsername &&
          ownerAvatar == other.ownerAvatar &&
          polygonWkt == other.polygonWkt &&
          defenseLevel == other.defenseLevel &&
          badgeEarned == other.badgeEarned &&
          listEquals(badgesEarned, other.badgesEarned) &&
          shareText == other.shareText;

  @override
  int get hashCode =>
      status.hashCode ^
      message.hashCode ^
      territoryId.hashCode ^
      territoryName.hashCode ^
      areaKm2.hashCode ^
      perimeterKm.hashCode ^
      ownerUsername.hashCode ^
      ownerAvatar.hashCode ^
      polygonWkt.hashCode ^
      defenseLevel.hashCode ^
      badgeEarned.hashCode ^
      Object.hashAll(badgesEarned) ^
      shareText.hashCode;
}
