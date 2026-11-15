import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/services/app_info_service.dart';

void main() {
  group('AppInfoService Tests', () {
    test('getAppConfig sends GET /api/v1/app/config and parses response',
        () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        if (request.url.path == '/api/v1/app/config') {
          return http.Response(
            jsonEncode({
              'app_name': 'BASER',
              'tagline': 'YOUR RUN. YOUR TERRITORY. A BIGGER WORLD.',
              'version': '1.0.0',
              'active_season': 'Season 1: Coastal Turf Wars',
              'welcome_quote': 'Run. Explore. Claim. Belong.',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final service = AppInfoService(client: ApiClient(httpClient: mockClient));
      final res = await service.getAppConfig();

      expect(capturedUri.path, '/api/v1/app/config');
      expect(res.appName, 'BASER');
      expect(res.activeSeason, 'Season 1: Coastal Turf Wars');
    });

    test(
        'getColorPalette sends GET /api/v1/app/color-palette and parses colors',
        () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        if (request.url.path == '/api/v1/app/color-palette') {
          return http.Response(
            jsonEncode({
              'colors': [
                {'name': 'Neon Cyan', 'hex': '#00E5FF'},
                {'name': 'Electric Magenta', 'hex': '#E91E63'},
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final service = AppInfoService(client: ApiClient(httpClient: mockClient));
      final res = await service.getColorPalette();

      expect(capturedUri.path, '/api/v1/app/color-palette');
      expect(res.colors.length, 2);
      expect(res.colors.first.name, 'Neon Cyan');
      expect(res.colors.first.hex, '#00E5FF');
    });
  });
}
