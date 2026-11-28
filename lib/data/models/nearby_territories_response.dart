import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/nearby_territory_item.dart';

class NearbyTerritoriesResponse {
  final double latitude;
  final double longitude;
  final double radiusKm;
  final int totalNearby;
  final List<NearbyTerritoryItem> territories;

  const NearbyTerritoriesResponse({
    required this.latitude,
    required this.longitude,
    required this.radiusKm,
    required this.totalNearby,
    this.territories = const [],
  });

  factory NearbyTerritoriesResponse.fromJson(Map<String, dynamic> json) {
    final list = json['territories'] as List? ?? [];
    return NearbyTerritoriesResponse(
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      radiusKm: (json['radius_km'] as num?)?.toDouble() ?? 0.0,
      totalNearby: json['total_nearby'] as int? ?? list.length,
      territories: list
          .map((t) => NearbyTerritoryItem.fromJson(t as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'radius_km': radiusKm,
        'total_nearby': totalNearby,
        'territories': territories.map((t) => t.toJson()).toList(),
      };

  NearbyTerritoriesResponse copyWith({
    double? latitude,
    double? longitude,
    double? radiusKm,
    int? totalNearby,
    List<NearbyTerritoryItem>? territories,
  }) {
    return NearbyTerritoriesResponse(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusKm: radiusKm ?? this.radiusKm,
      totalNearby: totalNearby ?? this.totalNearby,
      territories: territories ?? this.territories,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NearbyTerritoriesResponse &&
          runtimeType == other.runtimeType &&
          latitude == other.latitude &&
          longitude == other.longitude &&
          radiusKm == other.radiusKm &&
          totalNearby == other.totalNearby &&
          listEquals(territories, other.territories);

  @override
  int get hashCode =>
      latitude.hashCode ^
      longitude.hashCode ^
      radiusKm.hashCode ^
      totalNearby.hashCode ^
      Object.hashAll(territories);
}
