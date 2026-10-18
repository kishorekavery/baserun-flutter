import '../config/api_config.dart';
import '../models/auth_models.dart';
import 'api_client.dart';

class AuthService {
  AuthService({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  /// Flutter Login Endpoint: POST /auth/login
  /// Accepts identifier (email or username) + password
  Future<LoginResponse> login({
    String? identifier,
    String? email,
    String? username,
    required String password,
  }) async {
    final body = <String, dynamic>{'password': password};

    if (identifier != null && identifier.trim().isNotEmpty) {
      final clean = identifier.trim();
      if (clean.contains('@')) {
        body['email'] = clean;
      } else {
        body['username'] = clean;
      }
    } else {
      if (email != null && email.trim().isNotEmpty) {
        body['email'] = email.trim();
      }
      if (username != null && username.trim().isNotEmpty) {
        body['username'] = username.trim();
      }
    }

    if (!body.containsKey('email') && !body.containsKey('username')) {
      throw ApiException('Either username or email is required.');
    }

    final result = await _api.post(ApiConfig.loginPath, body);
    await _saveTokenIfPresent(result);
    return LoginResponse.fromJson(result);
  }

  /// Flutter Register Endpoint: POST /auth/register
  /// Matches RegisterRequest: username, email, password, confirm_password, first_name, last_name, phone
  Future<RegisterResponse> register({
    required String username,
    required String email,
    required String password,
    String? confirmPassword,
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    final body = <String, dynamic>{
      'username': username.trim(),
      'email': email.trim(),
      'password': password,
      'confirm_password': confirmPassword ?? password,
      'first_name': (firstName != null && firstName.trim().isNotEmpty)
          ? firstName.trim()
          : 'Runner',
    };
    if (lastName != null && lastName.trim().isNotEmpty) {
      body['last_name'] = lastName.trim();
    }
    if (phone != null && phone.trim().isNotEmpty) {
      body['phone'] = phone.trim();
    }

    final result = await _api.post(ApiConfig.registerPath, body);
    await _saveTokenIfPresent(result);
    return RegisterResponse.fromJson(result);
  }

  /// Screen 3: Register - Real-time username availability check: GET /auth/check-username?username=...
  /// Shows the green checkmark on Screen 3 & 4
  Future<CheckUsernameResponse> checkUsername(String username) async {
    final result = await _api.get(
      ApiConfig.checkUsernamePath,
      queryParameters: {'username': username.trim()},
    );
    return CheckUsernameResponse.fromJson(result);
  }

  /// Screen 2: Login - Continue with Google or Continue with Apple: POST /auth/social-login
  /// Authenticates existing social user or creates a seamless runner account
  Future<LoginResponse> socialLogin({
    required String provider,
    required String token,
    String? email,
    String? name,
  }) async {
    final body = <String, dynamic>{
      'provider': provider.toLowerCase().trim(),
      'token': token,
    };
    if (email != null && email.trim().isNotEmpty) {
      body['email'] = email.trim();
    }
    if (name != null && name.trim().isNotEmpty) {
      body['name'] = name.trim();
    }

    final result = await _api.post(ApiConfig.socialLoginPath, body);
    await _saveTokenIfPresent(result);
    return LoginResponse.fromJson(result);
  }

  /// Screen 4: Choose Your Identity: PUT /users/identity
  /// Pick username, territory_color (#00E5FF) and avatar_url
  Future<IdentityResponse> updateIdentity({
    String? username,
    String? territoryColor,
    String? avatarUrl,
  }) async {
    final body = <String, dynamic>{};
    if (username != null && username.trim().isNotEmpty) {
      body['username'] = username.trim();
    }
    if (territoryColor != null && territoryColor.trim().isNotEmpty) {
      body['territory_color'] = territoryColor.trim();
    }
    if (avatarUrl != null && avatarUrl.trim().isNotEmpty) {
      body['avatar_url'] = avatarUrl.trim();
    }

    final result = await _api.put(
      ApiConfig.identityPath,
      body,
      authenticated: true,
    );
    return IdentityResponse.fromJson(result);
  }

  /// Screen 4: Fetch official 10 curated color swatches: GET /api/v1/app/color-palette
  Future<List<ColorPaletteItemModel>> getColorPalette() async {
    try {
      final result = await _api.get(ApiConfig.colorPalettePath);
      final list = result['colors'] as List? ?? [];
      return list
          .map((c) => ColorPaletteItemModel.fromJson(c as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [
        ColorPaletteItemModel(name: 'Neon Cyan', hex: '#00E5FF'),
        ColorPaletteItemModel(name: 'Electric Magenta', hex: '#E91E63'),
        ColorPaletteItemModel(name: 'Solar Orange', hex: '#FF9100'),
        ColorPaletteItemModel(name: 'Volt Lime', hex: '#76FF03'),
        ColorPaletteItemModel(name: 'Sunburst Yellow', hex: '#FFEA00'),
        ColorPaletteItemModel(name: 'Ocean Blue', hex: '#00B0FF'),
        ColorPaletteItemModel(name: 'Deep Purple', hex: '#7C4DFF'),
        ColorPaletteItemModel(name: 'Crimson Red', hex: '#FF1744'),
        ColorPaletteItemModel(name: 'Hot Pink', hex: '#F50057'),
        ColorPaletteItemModel(name: 'Stealth Charcoal', hex: '#37474F'),
      ];
    }
  }

  /// Screen 12 & Profile: GET /users/me
  Future<UserProfileModel> getProfile() async {
    final result = await _api.get(ApiConfig.profilePath, authenticated: true);
    return UserProfileModel.fromJson(result);
  }

  /// Backward-compatible profile save forwarding to updateIdentity
  Future<IdentityResponse> saveProfile({
    required String username,
    String? displayName,
    required String playerColor,
  }) {
    return updateIdentity(
      username: username,
      territoryColor: playerColor,
    );
  }

  Future<void> logout() => _api.clearToken();

  Future<bool> isAuthenticated() async {
    final token = await _api.getToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> _saveTokenIfPresent(Map<String, dynamic> result) async {
    final token = result['access_token'] ?? result['token'];
    if (token is String && token.isNotEmpty) {
      await _api.saveToken(token);
    }
  }
}
