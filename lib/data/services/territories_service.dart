import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/challenge_request.dart';
import 'package:run_to_claim/data/models/challenge_response.dart';
import 'package:run_to_claim/data/models/claim_from_run_request.dart';
import 'package:run_to_claim/data/models/home_map_response.dart';
import 'package:run_to_claim/data/models/nearby_territories_response.dart';
import 'package:run_to_claim/data/models/territory_claimed_response.dart';
import 'package:run_to_claim/data/models/territory_detail_response.dart';

class TerritoriesService {
  final ApiClient _client;

  TerritoriesService({ApiClient? client}) : _client = client ?? ApiClient();

  Future<AuthType> _getAuth() async {
    final token = await _client.tokenStore.getToken();
    return (token != null && token.isNotEmpty)
        ? AuthType.bearer
        : AuthType.none;
  }

  /// Screen 5: Location Permission Screen - Nearby Territories Preview
  /// GET /api/v1/territories/nearby?lat={lat}&lng={lng}&radius_km=5.0
  /// Auth: None
  Future<NearbyTerritoriesResponse> getNearbyTerritories({
    double? lat,
    double? lng,
    double? radiusKm,
  }) async {
    final params = <String, dynamic>{};
    if (lat != null) params['lat'] = lat;
    if (lng != null) params['lng'] = lng;
    if (radiusKm != null) params['radius_km'] = radiusKm;

    final response = await _client.get(
      '/api/v1/territories/nearby',
      queryParameters: params.isNotEmpty ? params : null,
    );
    return NearbyTerritoriesResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 6: Home Map
  /// GET /api/v1/map/home?user_id={id}&lat={lat}&lng={lng}
  /// Auth: None
  /// Auth: Optional — a token personalises `is_user_territory` etc.
  /// Pass a viewport (all four bounds) to load what's on screen; `lat`/`lng`
  /// are still sent for older backends that only understand a centre point.
  Future<HomeMapResponse> getHomeMap({
    String? userId,
    double? lat,
    double? lng,
    double? radiusKm,
    double? minLat,
    double? minLng,
    double? maxLat,
    double? maxLng,
  }) async {
    final params = <String, dynamic>{};
    if (userId != null) params['user_id'] = userId;
    if (lat != null) params['lat'] = lat;
    if (lng != null) params['lng'] = lng;
    if (radiusKm != null) params['radius_km'] = radiusKm;
    if (minLat != null && minLng != null && maxLat != null && maxLng != null) {
      params['min_lat'] = minLat;
      params['min_lng'] = minLng;
      params['max_lat'] = maxLat;
      params['max_lng'] = maxLng;
    }

    final response = await _client.get(
      '/api/v1/map/home',
      queryParameters: params.isNotEmpty ? params : null,
      auth: AuthType.optional,
    );
    return HomeMapResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 8 -> Screen 9: Territory Claimed
  /// POST /api/v1/territories/claim-from-run
  /// Auth: Bearer Token
  Future<TerritoryClaimedResponse> claimTerritoryFromRun(
    ClaimFromRunRequest request,
  ) async {
    final auth = await _getAuth();
    final response = await _client.post(
      '/api/v1/territories/claim-from-run',
      body: request.toJson(),
      auth: auth,
    );
    return TerritoryClaimedResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 10: Territory Details Modal
  /// GET /api/v1/territories/{territory_id}?current_user_id={id}
  /// Auth: None
  Future<TerritoryDetailResponse> getTerritoryDetails(
    int territoryId, {
    String? currentUserId,
  }) async {
    final params = <String, dynamic>{};
    if (currentUserId != null) params['current_user_id'] = currentUserId;

    final response = await _client.get(
      '/api/v1/territories/$territoryId',
      queryParameters: params.isNotEmpty ? params : null,
      auth: AuthType.optional,
    );
    return TerritoryDetailResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 10: Challenge Territory Owner
  /// POST /api/v1/territories/{territory_id}/challenge
  /// Auth: Bearer Token
  Future<ChallengeResponse> challengeTerritory(
    int territoryId, [
    ChallengeRequest? request,
  ]) async {
    final auth = await _getAuth();
    final response = await _client.post(
      '/api/v1/territories/$territoryId/challenge',
      body: request != null ? request.toJson() : <String, dynamic>{},
      auth: auth,
    );
    return ChallengeResponse.fromJson(response as Map<String, dynamic>);
  }
}
