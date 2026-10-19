import '../api/api_client.dart';
import '../models/activity_telemetry_response.dart';
import '../models/finish_run_request.dart';
import '../models/gps_point.dart';
import '../models/live_run_stats_response.dart';
import '../models/run_control_response.dart';
import '../models/run_summary_response.dart';
import '../models/start_run_request.dart';
import '../models/start_run_response.dart';
import '../models/telemetry_response.dart';

class RunsService {
  final ApiClient _client;

  RunsService({ApiClient? client}) : _client = client ?? ApiClient();

  /// Screen 6: Home Map - Start Run Session
  /// POST /api/v1/runs/start
  // TODO(security): verify spec intent - mutates user activity without bearer token
  Future<StartRunResponse> startRun(StartRunRequest request) async {
    final response = await _client.post(
      '/api/v1/runs/start',
      body: request.toJson(),
    );
    return StartRunResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 7: Run In Progress - Stream GPS telemetry buffer
  /// POST /api/v1/runs/{activity_id}/telemetry
  Future<TelemetryResponse> postTelemetry({
    required String activityId,
    required String userId,
    required List<GpsPoint> points,
  }) async {
    final encodedId = Uri.encodeComponent(activityId);
    final response = await _client.post(
      '/api/v1/runs/$encodedId/telemetry',
      body: {
        'activity_id': activityId,
        'user_id': userId,
        'points': points.map((p) => p.toJson()).toList(),
      },
    );
    return TelemetryResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 7: Pause running timer
  /// POST /api/v1/runs/{activity_id}/pause
  Future<RunControlResponse> pauseRun(String activityId) async {
    final encodedId = Uri.encodeComponent(activityId);
    final response = await _client.post('/api/v1/runs/$encodedId/pause');
    return RunControlResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 7: Resume paused run
  /// POST /api/v1/runs/{activity_id}/resume
  Future<RunControlResponse> resumeRun(String activityId) async {
    final encodedId = Uri.encodeComponent(activityId);
    final response = await _client.post('/api/v1/runs/$encodedId/resume');
    return RunControlResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 7: Live HUD metrics (distance, duration, pace, speed)
  /// GET /api/v1/runs/{activity_id}/live
  Future<LiveRunStatsResponse> getLiveRunStats(String activityId) async {
    final encodedId = Uri.encodeComponent(activityId);
    final response = await _client.get('/api/v1/runs/$encodedId/live');
    return LiveRunStatsResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 8: Run Summary - Finalizes run session
  /// POST /api/v1/runs/{activity_id}/finish
  Future<RunSummaryResponse> finishRun(
    String activityId,
    FinishRunRequest request,
  ) async {
    final encodedId = Uri.encodeComponent(activityId);
    final response = await _client.post(
      '/api/v1/runs/$encodedId/finish',
      body: request.toJson(),
    );
    return RunSummaryResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 8: Review completed run summary card
  /// GET /api/v1/runs/{activity_id}/summary
  Future<RunSummaryResponse> getRunSummary(String activityId) async {
    final encodedId = Uri.encodeComponent(activityId);
    final response = await _client.get('/api/v1/runs/$encodedId/summary');
    return RunSummaryResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Get recorded GPS breadcrumb points for an activity
  /// GET /api/v1/bases/telemetry/{activity_id}
  Future<ActivityTelemetryResponse> getActivityTelemetry(String activityId) async {
    final encodedId = Uri.encodeComponent(activityId);
    final response = await _client.get('/api/v1/bases/telemetry/$encodedId');
    return ActivityTelemetryResponse.fromJson(response as Map<String, dynamic>);
  }
}
