import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/api/api_client.dart';
import 'package:run_to_claim/models/finish_run_request.dart';
import 'package:run_to_claim/models/gps_point.dart';
import 'package:run_to_claim/models/start_run_request.dart';
import 'package:run_to_claim/services/runs_service.dart';

void main() {
  group('RunsService Tests', () {
    test('startRun sends POST /api/v1/runs/start and returns StartRunResponse', () async {
      late Uri capturedUri;
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'activity_id': 'act_run_123',
            'user_id': '1',
            'title': 'Marina Beach Loop',
            'status': 'in_progress',
            'start_time': '2026-10-19T06:00:00Z',
            'message': 'Run session started successfully',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = RunsService(client: ApiClient(httpClient: mockClient));
      final res = await service.startRun(const StartRunRequest(
        userId: '1',
        title: 'Marina Beach Loop',
      ));

      expect(capturedUri.path, '/api/v1/runs/start');
      expect(capturedBody['user_id'], '1');
      expect(capturedBody['title'], 'Marina Beach Loop');
      expect(res.activityId, 'act_run_123');
      expect(res.status, 'in_progress');
    });

    test('postTelemetry serializes List<GpsPoint> to {"points": [...]} and sends POST /api/v1/runs/{id}/telemetry', () async {
      late Uri capturedUri;
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'telemetry recorded',
            'saved_points': 2,
            'total_received': 2,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = RunsService(client: ApiClient(httpClient: mockClient));
      final points = [
        GpsPoint(
          latitude: 13.0827,
          longitude: 80.2707,
          timestamp: DateTime.parse('2026-10-19T06:01:00Z'),
          speed: 2.8,
          accuracy: 5.0,
        ),
        GpsPoint(
          latitude: 13.0830,
          longitude: 80.2710,
          timestamp: DateTime.parse('2026-10-19T06:01:05Z'),
          speed: 3.1,
          accuracy: 4.5,
        ),
      ];

      final res = await service.postTelemetry(
        activityId: 'act_run_123',
        userId: '1',
        points: points,
      );

      expect(capturedUri.path, '/api/v1/runs/act_run_123/telemetry');
      expect(capturedBody['activity_id'], 'act_run_123');
      expect(capturedBody['user_id'], '1');
      expect(capturedBody['points'], isA<List>());
      expect((capturedBody['points'] as List).length, 2);
      expect((capturedBody['points'] as List).first['latitude'], 13.0827);
      expect(res.savedPoints, 2);
    });

    test('pauseRun sends POST /api/v1/runs/{id}/pause', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'activity_id': 'act_run_123',
            'status': 'paused',
            'message': 'Run paused',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = RunsService(client: ApiClient(httpClient: mockClient));
      final res = await service.pauseRun('act_run_123');

      expect(capturedUri.path, '/api/v1/runs/act_run_123/pause');
      expect(res.status, 'paused');
    });

    test('resumeRun sends POST /api/v1/runs/{id}/resume', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'activity_id': 'act_run_123',
            'status': 'in_progress',
            'message': 'Run resumed',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = RunsService(client: ApiClient(httpClient: mockClient));
      final res = await service.resumeRun('act_run_123');

      expect(capturedUri.path, '/api/v1/runs/act_run_123/resume');
      expect(res.status, 'in_progress');
    });

    test('getLiveRunStats sends GET /api/v1/runs/{id}/live and parses stats', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'activity_id': 'act_run_123',
            'status': 'in_progress',
            'distance_km': 5.21,
            'duration_seconds': 1938,
            'duration_formatted': '32:18',
            'pace_formatted': "6'11\"",
            'current_speed_kmh': 9.7,
            'points_count': 142,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = RunsService(client: ApiClient(httpClient: mockClient));
      final res = await service.getLiveRunStats('act_run_123');

      expect(capturedUri.path, '/api/v1/runs/act_run_123/live');
      expect(res.distanceKm, 5.21);
      expect(res.durationFormatted, '32:18');
      expect(res.pointsCount, 142);
    });

    test('finishRun sends POST /api/v1/runs/{id}/finish with FinishRunRequest', () async {
      late Uri capturedUri;
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'activity_id': 'act_run_123',
            'user_id': '1',
            'title': 'Marina Beach Loop',
            'status': 'completed',
            'date_formatted': 'Nov 10, 2024 - 06:42 AM',
            'distance_km': 5.21,
            'duration_formatted': '32:18',
            'pace_formatted': "6'11\"",
            'steps': 6982,
            'calories': 412,
            'avg_speed_kmh': 9.7,
            'elevation_gain_m': 12.0,
            'can_claim_territory': true,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = RunsService(client: ApiClient(httpClient: mockClient));
      final res = await service.finishRun(
        'act_run_123',
        const FinishRunRequest(
          steps: 6982,
          calories: 412,
          elevationGainM: 12.0,
        ),
      );

      expect(capturedUri.path, '/api/v1/runs/act_run_123/finish');
      expect(capturedBody['steps'], 6982);
      expect(capturedBody['calories'], 412);
      expect(res.canClaimTerritory, true);
      expect(res.steps, 6982);
    });

    test('getRunSummary sends GET /api/v1/runs/{id}/summary', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'activity_id': 'act_run_123',
            'user_id': '1',
            'title': 'Marina Beach Loop',
            'status': 'completed',
            'date_formatted': 'Nov 10, 2024 - 06:42 AM',
            'distance_km': 5.21,
            'duration_formatted': '32:18',
            'pace_formatted': "6'11\"",
            'steps': 6982,
            'calories': 412,
            'avg_speed_kmh': 9.7,
            'elevation_gain_m': 12.0,
            'can_claim_territory': true,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = RunsService(client: ApiClient(httpClient: mockClient));
      final res = await service.getRunSummary('act_run_123');

      expect(capturedUri.path, '/api/v1/runs/act_run_123/summary');
      expect(res.title, 'Marina Beach Loop');
    });

    test('getActivityTelemetry sends GET /api/v1/bases/telemetry/{id}', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'activity_id': 'act_run_123',
            'user_id': '1',
            'total_points': 1,
            'points': [
              {
                'latitude': 13.0827,
                'longitude': 80.2707,
                'altitude': 10.0,
                'speed': 3.0,
                'accuracy': 4.0,
                'timestamp': '2026-10-19T06:00:00Z',
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = RunsService(client: ApiClient(httpClient: mockClient));
      final res = await service.getActivityTelemetry('act_run_123');

      expect(capturedUri.path, '/api/v1/bases/telemetry/act_run_123');
      expect(res.totalPoints, 1);
      expect(res.points.first.latitude, 13.0827);
    });
  });
}
