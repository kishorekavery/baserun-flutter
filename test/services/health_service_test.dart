import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/api/api_client.dart';
import 'package:run_to_claim/services/health_service.dart';

void main() {
  group('HealthService Tests', () {
    test('getRootHealth sends GET / and parses response', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        if (request.url.path == '/') {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'message': 'Welcome to the Runners Application!',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final service = HealthService(client: ApiClient(httpClient: mockClient));
      final res = await service.getRootHealth();

      expect(capturedUri.path, '/');
      expect(res.status, 'ok');
      expect(res.message, 'Welcome to the Runners Application!');
    });

    test('getDbHealth sends GET /health/db and parses database status', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        if (request.url.path == '/health/db') {
          return http.Response(
            jsonEncode({
              'sqlite': {'path': 'baserun.db', 'status': 'ready'},
              'external_db': {'configured': false},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final service = HealthService(client: ApiClient(httpClient: mockClient));
      final res = await service.getDbHealth();

      expect(capturedUri.path, '/health/db');
      expect(res.sqlite['status'], 'ready');
      expect(res.externalDb?['configured'], false);
    });
  });
}
