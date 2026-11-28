import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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

class SecureTokenStore implements TokenStore {
  final FlutterSecureStorage _storage;
  String? _cachedToken;
  static const _key = 'access_token';

  SecureTokenStore({FlutterSecureStorage? storage, String? initialToken})
      : _storage = storage ?? const FlutterSecureStorage(),
        _cachedToken = initialToken;

  @override
  Future<String?> getToken() async {
    if (_cachedToken != null) return _cachedToken;
    try {
      _cachedToken = await _storage.read(key: _key);
    } catch (_) {
      // Fallback for headless tests where platform channel is not present
    }
    return _cachedToken;
  }

  @override
  Future<void> saveToken(String token) async {
    _cachedToken = token;
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {}
  }

  @override
  Future<void> clearToken() async {
    _cachedToken = null;
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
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
  static const String productionUrl =
      'https://baserun-backend-gamma.vercel.app';
  static const String defaultMapboxAccessToken = '';

  static String? _customMapboxToken;

  /// Active Mapbox access token (.env > --dart-define > default)
  static String get mapboxAccessToken {
    if (_customMapboxToken != null && _customMapboxToken!.isNotEmpty) {
      return _customMapboxToken!;
    }
    if (dotenv.isInitialized) {
      final token = dotenv.maybeGet('MAPBOX_ACCESS_TOKEN');
      if (token != null && token.trim().isNotEmpty) {
        return token.trim();
      }
    }
    const dartDefine =
        String.fromEnvironment('MAPBOX_ACCESS_TOKEN', defaultValue: '');
    if (dartDefine.isNotEmpty) {
      return dartDefine;
    }
    return defaultMapboxAccessToken;
  }

  /// Change Mapbox access token at runtime
  static void setMapboxAccessToken(String token) {
    _customMapboxToken = token.trim();
  }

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

    final envName =
        dotenv.isInitialized ? dotenv.maybeGet('ENVIRONMENT') : null;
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
      final val =
          dotenv.maybeGet('BACKEND_URL') ?? dotenv.maybeGet('API_BASE_URL');
      if (val != null && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    const dartDefine = String.fromEnvironment('BACKEND_URL', defaultValue: '');
    if (dartDefine.isNotEmpty) {
      return dartDefine;
    }
    const dartDefineApi =
        String.fromEnvironment('API_BASE_URL', defaultValue: '');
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
    _customMapboxToken = null;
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
}
