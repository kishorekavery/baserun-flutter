import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/enums.dart';
import 'package:run_to_claim/data/models/login_request.dart';
import 'package:run_to_claim/data/models/register_request.dart';
import 'package:run_to_claim/data/models/social_login_request.dart';
import 'package:run_to_claim/data/services/auth_service.dart';

void main() {
  group('AuthService Tests', () {
    test('login aliases /auth/login to /api/v1/bases/login and stores token',
        () async {
      late Uri capturedUri;
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'access_token': 'jwt_access_token_123',
            'token': 'jwt_access_token_123',
            'token_type': 'bearer',
            'message': 'login successful',
            'expires_in': 604800,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final tokenStore = InMemoryTokenStore();
      ApiConfig.setTokenStore(tokenStore);
      final client = ApiClient(httpClient: mockClient, tokenStore: tokenStore);
      final auth = AuthService(client: client);

      final res = await auth.login(const LoginRequest(
        username: 'adventurer99',
        password: 'Password123!',
      ));

      // Assert alias redirect
      expect(capturedUri.path, '/api/v1/bases/login');
      expect(capturedBody['username'], 'adventurer99');
      expect(capturedBody['password'], 'Password123!');
      expect(res.accessToken, 'jwt_access_token_123');

      // Assert token stored
      final storedToken = await ApiConfig.getToken();
      expect(storedToken, 'jwt_access_token_123');
    });

    test(
        'register aliases /auth/register to /api/v1/bases/register and stores token',
        () async {
      late Uri capturedUri;
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'message': 'user created',
            'token': 'jwt_register_token',
            'access_token': 'jwt_register_token',
            'user_id': '42',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final tokenStore = InMemoryTokenStore();
      ApiConfig.setTokenStore(tokenStore);
      final client = ApiClient(httpClient: mockClient, tokenStore: tokenStore);
      final auth = AuthService(client: client);

      final res = await auth.register(const RegisterRequest(
        username: 'new_runner',
        email: 'runner@example.com',
        password: 'SecretPassword123',
        firstName: 'Speedy',
      ));

      expect(capturedUri.path, '/api/v1/bases/register');
      expect(capturedBody['username'], 'new_runner');
      expect(capturedBody['email'], 'runner@example.com');
      expect(res.userId, '42');
      expect(await ApiConfig.getToken(), 'jwt_register_token');
    });

    test('checkUsername sends query param to /auth/check-username', () async {
      late Uri capturedUri;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'username': 'runner99',
            'available': true,
            'message': 'Username is available',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final auth = AuthService(client: ApiClient(httpClient: mockClient));
      final res = await auth.checkUsername('runner99');

      expect(capturedUri.path, '/auth/check-username');
      expect(capturedUri.queryParameters['username'], 'runner99');
      expect(res.available, true);
    });

    test('socialLogin sends SocialLoginRequest payload', () async {
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'access_token': 'social_token',
            'token_type': 'bearer',
            'message': 'login successful',
            'expires_in': 604800,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final tokenStore = InMemoryTokenStore();
      ApiConfig.setTokenStore(tokenStore);
      final auth = AuthService(
          client: ApiClient(httpClient: mockClient, tokenStore: tokenStore));

      final res = await auth.socialLogin(const SocialLoginRequest(
        provider: SocialProvider.google,
        token: 'google_oauth_token',
        email: 'user@gmail.com',
        name: 'Google Runner',
      ));

      expect(capturedBody['provider'], 'google');
      expect(capturedBody['token'], 'google_oauth_token');
      expect(res.accessToken, 'social_token');
      expect(await ApiConfig.getToken(), 'social_token');
    });

    test('login handles 401 invalid credentials error properly', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'detail': 'invalid username or password'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      });

      final auth = AuthService(client: ApiClient(httpClient: mockClient));

      expect(
        () => auth.login(const LoginRequest(
          username: 'wrong_user',
          password: 'bad_password',
        )),
        throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
    });
  });
}
