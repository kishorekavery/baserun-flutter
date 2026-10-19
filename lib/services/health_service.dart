import '../api/api_client.dart';
import '../models/db_health_response.dart';
import '../models/root_health_response.dart';

class HealthService {
  final ApiClient _client;

  HealthService({ApiClient? client}) : _client = client ?? ApiClient();

  /// Root Welcome / Health Check
  /// GET /
  Future<RootHealthResponse> getRootHealth() async {
    final response = await _client.get('/');
    return RootHealthResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Database Connectivity and Health
  /// GET /health/db
  Future<DbHealthResponse> getDbHealth() async {
    final response = await _client.get('/health/db');
    return DbHealthResponse.fromJson(response as Map<String, dynamic>);
  }
}
