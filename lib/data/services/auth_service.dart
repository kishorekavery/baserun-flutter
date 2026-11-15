import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/check_username_response.dart';
import 'package:run_to_claim/data/models/color_palette_response.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/models/identity_response.dart';
import 'package:run_to_claim/data/models/login_request.dart';
import 'package:run_to_claim/data/models/login_response.dart';
import 'package:run_to_claim/data/models/register_request.dart';
import 'package:run_to_claim/data/models/register_response.dart';
import 'package:run_to_claim/data/models/social_login_request.dart';
import 'package:run_to_claim/data/models/update_identity_request.dart';
import 'app_info_service.dart';
import 'users_service.dart';

class AuthService {
  final ApiClient _client;

  AuthService({ApiClient? client, ApiClient? apiClient})
      : _client = client ?? apiClient ?? ApiClient();

  /// Screen 2: Login
  /// POST /auth/login (redirects to /api/v1/bases/login via alias map)
  ///
  /// The backend matches usernames and emails case-sensitively, while new
  /// accounts are stored lowercase. If the exact identifier isn't found and
  /// it contains capitals (keyboard auto-capitalisation, autofill), retry in
  /// lowercase so older mixed-case accounts and new ones both work.
  Future<LoginResponse> login(LoginRequest request) async {
    dynamic response;
    try {
      response = await _client.post('/auth/login', body: request.toJson());
    } on ApiException catch (e) {
      final lowered = LoginRequest(
        username: request.username?.toLowerCase(),
        email: request.email?.toLowerCase(),
        password: request.password,
      );
      final canRetry = e.isNotFound &&
          (lowered.username != request.username ||
              lowered.email != request.email);
      if (!canRetry) rethrow;
      response = await _client.post('/auth/login', body: lowered.toJson());
    }
    final res = LoginResponse.fromJson(response as Map<String, dynamic>);
    if (res.accessToken.isNotEmpty) {
      await ApiConfig.setToken(res.accessToken);
    }
    return res;
  }

  /// Screen 3: Register
  /// POST /auth/register (redirects to /api/v1/bases/register via alias map)
  Future<RegisterResponse> register(RegisterRequest request) async {
    final response = await _client.post(
      '/auth/register',
      body: request.toJson(),
    );
    final res = RegisterResponse.fromJson(response as Map<String, dynamic>);
    final token = res.accessToken ?? res.token;
    if (token != null && token.isNotEmpty) {
      await ApiConfig.setToken(token);
    }
    return res;
  }

  /// Screen 3: Username Availability Check
  /// GET /auth/check-username?username=...
  Future<CheckUsernameResponse> checkUsername(String username) async {
    final response = await _client.get(
      '/auth/check-username',
      queryParameters: {'username': username.trim()},
    );
    return CheckUsernameResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 2: Social Login (Google / Apple)
  /// POST /auth/social-login
  Future<LoginResponse> socialLogin(SocialLoginRequest request) async {
    final response = await _client.post(
      '/auth/social-login',
      body: request.toJson(),
    );
    final res = LoginResponse.fromJson(response as Map<String, dynamic>);
    if (res.accessToken.isNotEmpty) {
      await ApiConfig.setToken(res.accessToken);
    }
    return res;
  }

  // Token state helpers
  Future<void> logout() async {
    try {
      final token = await _client.tokenStore.getToken();
      if (token != null && token.isNotEmpty) {
        await _client.post(
          '/auth/logout',
          auth: AuthType.bearer,
        );
      }
    } catch (_) {
      // Gracefully continue clearing token locally if server unreachable
    } finally {
      await ApiConfig.clearToken();
    }
  }

  Future<bool> isAuthenticated() async {
    final token = await ApiConfig.getToken();
    return token != null && token.isNotEmpty;
  }

  // Backward compatibility bridges for Milestone 1 screens
  Future<FullUserProfileResponse> getProfile() {
    return UsersService(client: _client).getCurrentUserProfile();
  }

  Future<ColorPaletteResponse> getColorPalette() {
    return AppInfoService(client: _client).getColorPalette();
  }

  Future<IdentityResponse> updateIdentity({
    String? username,
    String? territoryColor,
    String? avatarUrl,
    String? firstName,
    String? lastName,
    String? bio,
    String? city,
  }) {
    return UsersService(client: _client).updateIdentity(
      UpdateIdentityRequest(
        username: username,
        territoryColor: territoryColor,
        avatarUrl: avatarUrl,
        firstName: firstName,
        lastName: lastName,
        bio: bio,
        city: city,
      ),
    );
  }
}
