import 'package:flutter_dotenv/flutter_dotenv.dart';

enum Environment {
  local,
  androidEmulator,
  iosSimulator,
  production,
  custom,
}

abstract class TokenStore {
  Future<String?> getToken();
  Future<void> saveToken(String token);
  Future<void> clearToken();
}

class InMemoryTokenStore implements TokenStore {
  String? _token;

  InMemoryTokenStore([this._token]);

  @override
  Future<String?> getToken() async => _token;

  @override
  Future<void> saveToken(String token) async {
    _token = token;
  }

  @override
  Future<void> clearToken() async {
    _token = null;
  }
}

class ApiConfig {
  ApiConfig._();

  static Environment _environment = Environment.local;
  static String? _customBaseUrl;
  static TokenStore _tokenStore = InMemoryTokenStore();

  static const String localUrl = 'http://127.0.0.1:8000';
  static const String androidEmulatorUrl = 'http://10.0.2.2:8000';
  static const String iosSimulatorUrl = 'http://localhost:8000';
  static const String productionUrl = 'https://baserun-backend-gamma.vercel.app';

  /// Initializes configuration from the .env asset file and environment variables.
  static Future<void> init({
    String envFileName = '.env',
    bool forceReload = false,
  }) async {
    if (!dotenv.isInitialized || forceReload) {
      try {
        await dotenv.load(fileName: envFileName);
      } catch (_) {
        // Graceful fallback if .env asset is not available (e.g. headless tests)
      }
    }
    _applyEnvConfig();
  }

  /// Load configuration directly from a string (useful for testing or dynamic config).
  static void loadFromString(String envContent) {
    dotenv.loadFromString(envString: envContent);
    _applyEnvConfig();
  }

  static void _applyEnvConfig() {
    final envUrl = _lookupEnvUrl();
    if (envUrl != null && envUrl.isNotEmpty) {
      _customBaseUrl = envUrl;
      _environment = Environment.custom;
    }

    final envName = dotenv.isInitialized ? dotenv.maybeGet('ENVIRONMENT') : null;
    if (envName != null && envName.isNotEmpty && envUrl == null) {
      switch (envName.toLowerCase().trim()) {
        case 'production':
        case 'prod':
        case 'vercel':
          _environment = Environment.production;
          break;
        case 'android_emulator':
        case 'androidemulator':
        case 'android':
          _environment = Environment.androidEmulator;
          break;
        case 'ios_simulator':
        case 'iossimulator':
        case 'ios':
          _environment = Environment.iosSimulator;
          break;
        case 'custom':
          _environment = Environment.custom;
          break;
        case 'local':
        default:
          _environment = Environment.local;
          break;
      }
    }
  }

  static String? _lookupEnvUrl() {
    if (dotenv.isInitialized) {
      final val = dotenv.maybeGet('BACKEND_URL') ?? dotenv.maybeGet('API_BASE_URL');
      if (val != null && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    const dartDefine = String.fromEnvironment('BACKEND_URL', defaultValue: '');
    if (dartDefine.isNotEmpty) {
      return dartDefine;
    }
    const dartDefineApi = String.fromEnvironment('API_BASE_URL', defaultValue: '');
    if (dartDefineApi.isNotEmpty) {
      return dartDefineApi;
    }
    return null;
  }

  /// Change the backend base URL at runtime.
  static void setBaseUrl(String url) {
    _customBaseUrl = url.trim();
    _environment = Environment.custom;
  }

  /// Change the target environment preset.
  static void setEnvironment(Environment env, {String? customUrl}) {
    _environment = env;
    _customBaseUrl = customUrl;
  }

  /// Reset environment configuration to default state.
  static void reset() {
    _environment = Environment.local;
    _customBaseUrl = null;
    _tokenStore = InMemoryTokenStore();
  }

  static void setTokenStore(TokenStore store) {
    _tokenStore = store;
  }

  static TokenStore get tokenStore => _tokenStore;
  static Environment get environment => _environment;
  static String? get customBaseUrl => _customBaseUrl;

  static String get baseUrl {
    switch (_environment) {
      case Environment.production:
        return _customBaseUrl ?? _lookupEnvUrl() ?? productionUrl;
      case Environment.androidEmulator:
        return androidEmulatorUrl;
      case Environment.iosSimulator:
        return iosSimulatorUrl;
      case Environment.custom:
        return _customBaseUrl ?? _lookupEnvUrl() ?? productionUrl;
      case Environment.local:
        return _lookupEnvUrl() ?? localUrl;
    }
  }


  static Future<String?> getToken() => _tokenStore.getToken();
  static Future<void> setToken(String token) => _tokenStore.saveToken(token);
  static Future<void> clearToken() => _tokenStore.clearToken();

  // Root / Health
  static const String rootHealthPath = '/';
  static const String dbHealthPath = '/health/db';

  // App Info
  static const String appConfigPath = '/api/v1/app/config';
  static const String colorPalettePath = '/api/v1/app/color-palette';

  // Auth & Aliases
  static const String loginAliasPath = '/auth/login';
  static const String registerAliasPath = '/auth/register';
  static const String checkUsernamePath = '/auth/check-username';
  static const String socialLoginPath = '/auth/social-login';

  // Core base auth paths
  static const String baseLoginPath = '/api/v1/bases/login';
  static const String baseRegisterPath = '/api/v1/bases/register';
  static const String baseMePath = '/api/v1/bases/me';
  static const String baseClaimPath = '/api/v1/bases/claim';
  static const String basesListPath = '/api/v1/bases';
  static const String baseTelemetryPath = '/api/v1/bases/telemetry';

  // Users
  static const String userMePath = '/users/me';
  static const String userIdentityPath = '/users/identity';
  static const String userProfilePath = '/users/profile';

  // Runs
  static const String runsStartPath = '/api/v1/runs/start';

  // Territories & Map
  static const String territoriesNearbyPath = '/api/v1/territories/nearby';
  static const String homeMapPath = '/api/v1/map/home';
  static const String claimTerritoryFromRunPath = '/api/v1/territories/claim-from-run';

  // Clubs
  static const String clubsPath = '/api/v1/clubs';
}
