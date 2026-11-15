import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run_to_claim/data/api/api_config.dart';

void main() {
  group('ApiConfig and .env Changeability Tests', () {
    setUp(() {
      ApiConfig.reset();
    });

    tearDown(() {
      dotenv.clean();
      ApiConfig.reset();
    });

    test('Default baseUrl is localUrl (http://127.0.0.1:8000)', () {
      expect(ApiConfig.baseUrl, 'http://127.0.0.1:8000');
      expect(ApiConfig.environment, Environment.local);
    });

    test('ApiConfig.setBaseUrl dynamically changes baseUrl at runtime', () {
      ApiConfig.setBaseUrl('https://staging-api.baserun.com');
      expect(ApiConfig.baseUrl, 'https://staging-api.baserun.com');
      expect(ApiConfig.environment, Environment.custom);
      expect(ApiConfig.customBaseUrl, 'https://staging-api.baserun.com');
    });

    test('ApiConfig.setEnvironment switches to androidEmulatorUrl', () {
      ApiConfig.setEnvironment(Environment.androidEmulator);
      expect(ApiConfig.baseUrl, 'http://10.0.2.2:8000');
      expect(ApiConfig.environment, Environment.androidEmulator);
    });

    test('ApiConfig.setEnvironment switches to iosSimulatorUrl', () {
      ApiConfig.setEnvironment(Environment.iosSimulator);
      expect(ApiConfig.baseUrl, 'http://localhost:8000');
      expect(ApiConfig.environment, Environment.iosSimulator);
    });

    test('ApiConfig.reset restores environment to local and clears custom url',
        () {
      ApiConfig.setBaseUrl('https://api.mycustombackend.com');
      expect(ApiConfig.baseUrl, 'https://api.mycustombackend.com');

      ApiConfig.reset();
      expect(ApiConfig.baseUrl, 'http://127.0.0.1:8000');
      expect(ApiConfig.environment, Environment.local);
      expect(ApiConfig.customBaseUrl, isNull);
    });

    test('Loads BACKEND_URL from dotenv content when initialized', () async {
      dotenv.loadFromString(
          envString:
              'BACKEND_URL=https://api.prod.baserun.com\nENVIRONMENT=custom\n');
      await ApiConfig.init();

      expect(ApiConfig.baseUrl, 'https://api.prod.baserun.com');
      expect(ApiConfig.environment, Environment.custom);
    });

    test(
        'Loads ENVIRONMENT preset from dotenv when BACKEND_URL is not provided',
        () async {
      dotenv.loadFromString(envString: 'ENVIRONMENT=android_emulator\n');
      await ApiConfig.init();

      expect(ApiConfig.baseUrl, 'http://10.0.2.2:8000');
      expect(ApiConfig.environment, Environment.androidEmulator);
    });

    test('ApiConfig.setEnvironment switches to productionUrl (Vercel)', () {
      ApiConfig.setEnvironment(Environment.production);
      expect(ApiConfig.baseUrl, 'https://baserun-backend-gamma.vercel.app');
      expect(ApiConfig.environment, Environment.production);
    });

    test('Loads Vercel backend URL from .env production config', () async {
      dotenv.loadFromString(
          envString:
              'BACKEND_URL=https://baserun-backend-gamma.vercel.app\nENVIRONMENT=production\n');
      await ApiConfig.init();

      expect(ApiConfig.baseUrl, 'https://baserun-backend-gamma.vercel.app');
      expect(ApiConfig.environment, Environment.custom);
    });

    test('ApiConfig provides Mapbox access token and supports dynamic update',
        () async {
      expect(ApiConfig.mapboxAccessToken, isA<String>());

      ApiConfig.setMapboxAccessToken('pk.custom_mapbox_token');
      expect(ApiConfig.mapboxAccessToken, 'pk.custom_mapbox_token');

      ApiConfig.reset();
      expect(ApiConfig.mapboxAccessToken, isNot('pk.custom_mapbox_token'));
    });
  });
}
