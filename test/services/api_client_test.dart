import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/api/api_config.dart';

void main() {
  ApiClient client(MockClientHandler handler,
          {String? token = 'tok', Duration? timeout}) =>
      ApiClient(
        httpClient: MockClient(handler),
        tokenStore: InMemoryTokenStore(token),
        baseUrl: 'https://api.test',
        timeout: timeout ?? const Duration(seconds: 25),
      );

  tearDown(() => ApiClient.onUnauthorized = null);

  test('turns FastAPI validation errors into readable messages', () async {
    final api = client((_) async => http.Response(
          '{"detail":[{"type":"string_too_short","loc":["body","password"],'
          '"msg":"String should have at least 6 characters"},'
          '{"type":"value_error","loc":["body","email"],'
          '"msg":"value is not a valid email address: An email address must have an @-sign."}]}',
          422,
        ));

    final error =
        await api.post('/auth/register', body: {}).then<ApiException?>(
      (_) => null,
      onError: (Object e) => e as ApiException,
    );

    expect(error!.statusCode, 422);
    expect(
      error.userMessage,
      'Password: String should have at least 6 characters\n'
      'Email: Value is not a valid email address',
    );
  });

  test('times out slow requests with a friendly message', () async {
    final api = client(
      (_) => Completer<http.Response>().future,
      timeout: const Duration(milliseconds: 20),
    );

    await expectLater(
      api.get('/'),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', 'timeout')
          .having((e) => e.userMessage, 'userMessage', contains('too long'))),
    );
  });

  test('network failures are reported as offline', () async {
    final api =
        client((_) async => throw http.ClientException('socket closed'));
    await expectLater(
      api.get('/'),
      throwsA(isA<ApiException>()
          .having((e) => e.isNetworkError, 'isNetworkError', isTrue)
          .having(
              (e) => e.userMessage, 'userMessage', contains('No connection'))),
    );
  });

  test('401 on an authenticated call notifies the session handler', () async {
    var expired = 0;
    ApiClient.onUnauthorized = () => expired++;
    final api = client(
        (_) async => http.Response('{"detail":"Not authenticated"}', 401));

    await expectLater(api.get('/users/me', auth: AuthType.bearer),
        throwsA(isA<ApiException>()));
    expect(expired, 1);

    // Login failures are 401 too but must not log anyone out.
    await expectLater(
        api.post('/auth/login', body: {}), throwsA(isA<ApiException>()));
    expect(expired, 1);
  });

  test('5xx bodies are not shown verbatim', () async {
    final api =
        client((_) async => http.Response('<html>Traceback ...</html>', 500));
    await expectLater(
      api.get('/'),
      throwsA(isA<ApiException>().having(
        (e) => e.userMessage,
        'userMessage',
        'Something went wrong on our side. Please try again shortly.',
      )),
    );
  });
}
