import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/data/models/check_username_response.dart';
import 'package:run_to_claim/data/models/color_palette_item.dart';
import 'package:run_to_claim/data/models/identity_response.dart';
import 'package:run_to_claim/data/models/login_response.dart';
import 'package:run_to_claim/data/models/register_request.dart';
import 'package:run_to_claim/data/models/register_response.dart';
import 'package:run_to_claim/data/models/social_login_request.dart';
import 'package:run_to_claim/data/models/enums.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/services/auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FlutterSecureStorage.setMockInitialValues({});

  group('Auth Model Deserialization Tests', () {
    test('CheckUsernameResponse parses backend payload correctly', () {
      final json = {
        'username': 'runner123',
        'available': true,
        'message': 'Username is available',
      };
      final res = CheckUsernameResponse.fromJson(json);
      expect(res.username, 'runner123');
      expect(res.available, true);
      expect(res.message, 'Username is available');
    });

    test('LoginResponse parses backend payload correctly', () {
      final json = {
        'access_token': 'fake_jwt_token',
        'token': 'fake_jwt_token',
        'token_type': 'bearer',
        'message': 'login successful',
        'expires_in': 604800,
      };
      final res = LoginResponse.fromJson(json);
      expect(res.accessToken, 'fake_jwt_token');
      expect(res.tokenType, 'bearer');
      expect(res.message, 'login successful');
      expect(res.expiresIn, 604800);
    });

    test('RegisterResponse parses backend payload correctly', () {
      final json = {
        'message': 'user created',
        'token': 'fake_token',
        'access_token': 'fake_token',
        'user_id': '42',
      };
      final res = RegisterResponse.fromJson(json);
      expect(res.message, 'user created');
      expect(res.accessToken, 'fake_token');
      expect(res.userId, '42');
    });

    test('IdentityResponse parses backend payload correctly', () {
      final json = {
        'user_id': '42',
        'username': 'blazer',
        'territory_color': '#00E5FF',
        'avatar_url': 'https://example.com/avatar.png',
        'message': 'Identity updated successfully',
      };
      final res = IdentityResponse.fromJson(json);
      expect(res.userId, '42');
      expect(res.username, 'blazer');
      expect(res.territoryColor, '#00E5FF');
      expect(res.message, 'Identity updated successfully');
    });

    test('ColorPaletteItem parses backend payload correctly', () {
      final json = {
        'name': 'Neon Cyan',
        'hex': '#00E5FF',
      };
      final res = ColorPaletteItem.fromJson(json);
      expect(res.name, 'Neon Cyan');
      expect(res.hex, '#00E5FF');
    });
  });

  group('AuthService End-to-End Payload Alignment', () {
    test('register sends matching RegisterRequest payload', () async {
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        if (request.url.path == '/auth/register' ||
            request.url.path == '/api/v1/bases/register') {
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'message': 'user created',
              'token': 'token_abc',
              'access_token': 'token_abc',
              'user_id': '10',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final apiClient = ApiClient(client: mockClient);
      final authService = AuthService(apiClient: apiClient);

      final result = await authService.register(
        const RegisterRequest(
          username: 'runner_pro',
          email: 'runner@example.com',
          password: 'Password123',
          confirmPassword: 'Password123',
          firstName: 'Runner',
        ),
      );

      expect(capturedBody['username'], 'runner_pro');
      expect(capturedBody['email'], 'runner@example.com');
      expect(capturedBody['password'], 'Password123');
      expect(capturedBody['confirm_password'], 'Password123');
      expect(capturedBody['first_name'], 'Runner');
      expect(result.userId, '10');
      expect(result.accessToken, 'token_abc');
    });

    test('checkUsername queries /auth/check-username?username=...', () async {
      late Uri capturedUri;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        if (request.url.path == '/auth/check-username') {
          return http.Response(
            jsonEncode({
              'username': request.url.queryParameters['username'],
              'available': true,
              'message': 'Username is available',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final apiClient = ApiClient(client: mockClient);
      final authService = AuthService(apiClient: apiClient);

      final result = await authService.checkUsername('speedster');

      expect(capturedUri.path, '/auth/check-username');
      expect(capturedUri.queryParameters['username'], 'speedster');
      expect(result.available, true);
    });

    test('socialLogin sends matching SocialLoginRequest payload', () async {
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        if (request.url.path == '/auth/social-login') {
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'access_token': 'social_token_jwt',
              'token': 'social_token_jwt',
              'token_type': 'bearer',
              'message': 'login successful',
              'expires_in': 604800,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final apiClient = ApiClient(client: mockClient);
      final authService = AuthService(apiClient: apiClient);

      final result = await authService.socialLogin(
        const SocialLoginRequest(
          provider: SocialProvider.google,
          token: 'oauth_token_123',
          email: 'alex@google.com',
          name: 'Alex Runner',
        ),
      );

      expect(capturedBody['provider'], 'google');
      expect(capturedBody['token'], 'oauth_token_123');
      expect(capturedBody['email'], 'alex@google.com');
      expect(capturedBody['name'], 'Alex Runner');
      expect(result.accessToken, 'social_token_jwt');
      expect(result.message, 'login successful');
    });

    test(
        'updateIdentity sends matching UpdateIdentityRequest to /users/identity',
        () async {
      late Map<String, dynamic> capturedBody;
      late Uri capturedUri;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        if (request.url.path == '/users/identity') {
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'user_id': '10',
              'username': capturedBody['username'],
              'territory_color': capturedBody['territory_color'],
              'avatar_url': capturedBody['avatar_url'] ?? '',
              'message': 'Identity updated successfully',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final apiClient = ApiClient(client: mockClient);
      final authService = AuthService(apiClient: apiClient);

      final result = await authService.updateIdentity(
        username: 'cyber_runner',
        territoryColor: '#00E5FF',
      );

      expect(capturedUri.path, '/users/identity');
      expect(capturedBody['username'], 'cyber_runner');
      expect(capturedBody['territory_color'], '#00E5FF');
      expect(result.territoryColor, '#00E5FF');
      expect(result.message, 'Identity updated successfully');
    });
  });
}
