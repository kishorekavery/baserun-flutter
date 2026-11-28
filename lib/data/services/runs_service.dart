import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/finish_run_request.dart';
import 'package:run_to_claim/data/models/gps_point.dart';
import 'package:run_to_claim/data/models/live_run_stats_response.dart';
import 'package:run_to_claim/data/models/run_control_response.dart';
import 'package:run_to_claim/data/models/run_path_response.dart';
import 'package:run_to_claim/data/models/run_summary_response.dart';
import 'package:run_to_claim/data/models/start_run_request.dart';
import 'package:run_to_claim/data/models/start_run_response.dart';
import 'package:run_to_claim/data/models/telemetry_response.dart';

class RunsService {
  final ApiClient _client;

  RunsService({ApiClient? client}) : _client = client ?? ApiClient();

  Future<AuthType> _getAuth() async {
    final token = await _client.tokenStore.getToken();
    return (token != null && token.isNotEmpty)
        ? AuthType.bearer
        : AuthType.none;
  }

  /// Screen 6: Home Map - Start Run Session
  /// POST /api/v1/runs/start
  /// Auth: Bearer Token
  Future<StartRunResponse> startRun(StartRunRequest request) async {
    final auth = await _getAuth();
    final response = await _client.post(
      '/api/v1/runs/start',
      body: request.toJson(),
      auth: auth,
    );
    return StartRunResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 7: Run In Progress - Stream GPS telemetry buffer
  /// POST /api/v1/runs/{activity_id}/telemetry
  /// Auth: Bearer Token
  Future<TelemetryResponse> postTelemetry({
    required String activityId,
    String? userId,
    required List<GpsPoint> points,
    int? steps,
    int? activeSeconds,
  }) async {
    final encodedId = Uri.encodeComponent(activityId);
    final auth = await _getAuth();
    final response = await _client.post(
      '/api/v1/runs/$encodedId/telemetry',
      body: {
        'activity_id': activityId,
        if (userId != null && userId.isNotEmpty) 'user_id': userId,
        'points': points.map((p) => p.toJson()).toList(),
        if (steps != null) 'steps': steps,
        if (activeSeconds != null) 'active_seconds': activeSeconds,
      },
      auth: auth,
    );
    return TelemetryResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 7: Pause running timer
  /// POST /api/v1/runs/{activity_id}/pause
  /// Auth: Bearer Token
  Future<RunControlResponse> pauseRun(String activityId) async {
    final encodedId = Uri.encodeComponent(activityId);
    final auth = await _getAuth();
    final response = await _client.post(
      '/api/v1/runs/$encodedId/pause',
      auth: auth,
    );
    return RunControlResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 7: Resume paused run
  /// POST /api/v1/runs/{activity_id}/resume
  /// Auth: Bearer Token
  Future<RunControlResponse> resumeRun(String activityId) async {
    final encodedId = Uri.encodeComponent(activityId);
    final auth = await _getAuth();
    final response = await _client.post(
      '/api/v1/runs/$encodedId/resume',
      auth: auth,
    );
    return RunControlResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 7: Live HUD metrics (distance, duration, pace, speed)
  /// GET /api/v1/runs/{activity_id}/live
  /// Auth: Bearer Token (run owner)
  Future<LiveRunStatsResponse> getLiveRunStats(String activityId) async {
    final encodedId = Uri.encodeComponent(activityId);
    final response = await _client.get(
      '/api/v1/runs/$encodedId/live',
      auth: AuthType.bearer,
    );
    return LiveRunStatsResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 7: Full Map Polyline Rendering
  /// GET /api/v1/runs/{activity_id}/path
  /// Auth: Bearer Token (run owner)
  Future<RunPathResponse> getRunPath(String activityId) async {
    final encodedId = Uri.encodeComponent(activityId);
    final response = await _client.get(
      '/api/v1/runs/$encodedId/path',
      auth: AuthType.bearer,
    );
    return RunPathResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 7 -> Screen 8: Run Summary - Finalizes run session
  /// POST /api/v1/runs/{activity_id}/finish
  /// Auth: Bearer Token
  Future<RunSummaryResponse> finishRun(
    String activityId,
    FinishRunRequest request,
  ) async {
    final encodedId = Uri.encodeComponent(activityId);
    final auth = await _getAuth();
    final response = await _client.post(
      '/api/v1/runs/$encodedId/finish',
      body: request.toJson(),
      auth: auth,
    );
    return RunSummaryResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 8: Review completed run summary card
  /// GET /api/v1/runs/{activity_id}/summary
  /// Auth: Bearer Token (run owner)
  Future<RunSummaryResponse> getRunSummary(String activityId) async {
    final encodedId = Uri.encodeComponent(activityId);
    final response = await _client.get(
      '/api/v1/runs/$encodedId/summary',
      auth: AuthType.bearer,
    );
    return RunSummaryResponse.fromJson(response as Map<String, dynamic>);
  }
}
