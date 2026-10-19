import '../api/api_client.dart';
import '../models/base_item.dart';
import '../models/base_list_response.dart';
import '../models/challenge_request.dart';
import '../models/challenge_response.dart';
import '../models/claim_base_response.dart';
import '../models/claim_from_run_request.dart';
import '../models/home_map_response.dart';
import '../models/nearby_territories_response.dart';
import '../models/run_path.dart';
import '../models/territory_claimed_response.dart';
import '../models/territory_detail_response.dart';

class TerritoriesService {
  final ApiClient _client;

  TerritoriesService({ApiClient? client}) : _client = client ?? ApiClient();

  /// Screen 5: Location Permission Screen - Nearby Territories Preview
  /// GET /api/v1/territories/nearby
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
  /// GET /api/v1/map/home
  Future<HomeMapResponse> getHomeMap({
    String? userId,
    double? lat,
    double? lng,
  }) async {
    final params = <String, dynamic>{};
    if (userId != null) params['user_id'] = userId;
    if (lat != null) params['lat'] = lat;
    if (lng != null) params['lng'] = lng;

    final response = await _client.get(
      '/api/v1/map/home',
      queryParameters: params.isNotEmpty ? params : null,
    );
    return HomeMapResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 9: Territory Claimed (Success Screen)
  /// POST /api/v1/territories/claim-from-run
  Future<TerritoryClaimedResponse> claimTerritoryFromRun(
    ClaimFromRunRequest request,
  ) async {
    final response = await _client.post(
      '/api/v1/territories/claim-from-run',
      body: request.toJson(),
    );
    return TerritoryClaimedResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 10: Territory Details
  /// GET /api/v1/territories/{territory_id}
  Future<TerritoryDetailResponse> getTerritoryDetails(
    int territoryId, {
    String? currentUserId,
  }) async {
    final params = <String, dynamic>{};
    if (currentUserId != null) params['current_user_id'] = currentUserId;

    final response = await _client.get(
      '/api/v1/territories/$territoryId',
      queryParameters: params.isNotEmpty ? params : null,
    );
    return TerritoryDetailResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 10: Challenge Territory Owner
  /// POST /api/v1/territories/{territory_id}/challenge
  Future<ChallengeResponse> challengeTerritory(
    int territoryId,
    ChallengeRequest request,
  ) async {
    final response = await _client.post(
      '/api/v1/territories/$territoryId/challenge',
      body: request.toJson(),
    );
    return ChallengeResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Core base claim endpoint
  /// POST /api/v1/bases/claim
  Future<ClaimBaseResponse> claimBase(RunPath request) async {
    final response = await _client.post(
      '/api/v1/bases/claim',
      body: request.toJson(),
    );
    return ClaimBaseResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Get claimed bases for map rendering with pagination
  /// GET /api/v1/bases
  Future<BaseListResponse> getBases({
    String? userId,
    int? limit,
    int? offset,
  }) async {
    final params = <String, dynamic>{};
    if (userId != null) params['user_id'] = userId;
    if (limit != null) params['limit'] = limit;
    if (offset != null) params['offset'] = offset;

    final response = await _client.get(
      '/api/v1/bases',
      queryParameters: params.isNotEmpty ? params : null,
    );
    return BaseListResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Get single claimed base by ID
  /// GET /api/v1/bases/{base_id}
  Future<BaseItem> getBaseById(int baseId) async {
    final response = await _client.get('/api/v1/bases/$baseId');
    return BaseItem.fromJson(response as Map<String, dynamic>);
  }
}
