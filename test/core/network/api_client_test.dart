import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';

void main() {
  group('ApiClient success responses', () {
    test('decodes a 200 response and sends the Accept header', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url, Uri.parse('https://api.example.test/students'));
        expect(
          request.headers.entries.any(
            (entry) =>
                entry.key.toLowerCase() == 'accept' &&
                entry.value == 'application/json',
          ),
          isTrue,
        );
        expect(
          request.headers.keys.any(
            (key) => key.toLowerCase() == 'content-type',
          ),
          isFalse,
        );
        expect(
          request.headers.keys.any(
            (key) => key.toLowerCase() == 'authorization',
          ),
          isFalse,
        );
        return http.Response('{"count":3}', 200);
      });
      final api = ApiClient(
        httpClient: client,
        baseUri: Uri.parse('https://api.example.test'),
      );
      addTearDown(api.close);

      expect(await api.get('/students'), {'count': 3});
    });

    test('encodes a POST body and decodes a 201 response', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.headers.entries.any(
            (entry) =>
                entry.key.toLowerCase() == 'content-type' &&
                entry.value == 'application/json',
          ),
          isTrue,
        );
        expect(jsonDecode(request.body), {'nom': 'École'});
        return http.Response('{"id":12}', 201);
      });
      final api = ApiClient(httpClient: client);
      addTearDown(api.close);

      expect(await api.post('/schools', {'nom': 'École'}), {'id': 12});
    });

    test('encodes a PUT body', () async {
      final client = MockClient((request) async {
        expect(request.method, 'PUT');
        expect(jsonDecode(request.body), {'nom': 'École'});
        return http.Response('{"id":12}', 200);
      });
      final api = ApiClient(httpClient: client);
      addTearDown(api.close);

      expect(await api.put('/schools/12', {'nom': 'École'}), {'id': 12});
    });

    test('returns null for an empty 204 response', () async {
      final api = ApiClient(
        httpClient: MockClient((_) async => http.Response('', 204)),
      );
      addTearDown(api.close);

      expect(await api.delete('/schools/12'), isNull);
    });
  });

  group('ApiClient HTTP errors', () {
    final errorTypes = <int, Matcher>{
      400: isA<ApiBadRequestException>(),
      401: isA<ApiUnauthorizedException>(),
      403: isA<ApiForbiddenException>(),
      404: isA<ApiNotFoundException>(),
      409: isA<ApiConflictException>(),
      422: isA<ApiUnprocessableEntityException>(),
      500: isA<ApiServerException>(),
    };

    for (final entry in errorTypes.entries) {
      test('maps HTTP ${entry.key} to a typed exception', () async {
        final client = MockClient(
          (_) async => http.Response(
            jsonEncode({'message': 'Erreur de test'}),
            entry.key,
          ),
        );
        final api = ApiClient(httpClient: client);
        addTearDown(api.close);

        await expectLater(api.get('/failure'), throwsA(entry.value));
      });
    }

    test('includes backend validation details for HTTP 400', () async {
      final api = ApiClient(
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'message': 'Données invalides.',
              'validationErrors': {'email': 'Adresse invalide'},
            }),
            400,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );
      addTearDown(api.close);

      await expectLater(
        api.post('/students', const {}),
        throwsA(
          isA<ApiBadRequestException>().having(
            (error) => error.message,
            'message',
            contains('email'),
          ),
        ),
      );
    });
  });

  test('converts request timeouts to a localized exception', () async {
    final client = MockClient(
      (_) => Future<http.Response>.delayed(
        const Duration(milliseconds: 50),
        () => http.Response('{}', 200),
      ),
    );
    final api = ApiClient(
      httpClient: client,
      requestTimeout: const Duration(milliseconds: 5),
    );
    addTearDown(api.close);

    await expectLater(
      api.get('/slow'),
      throwsA(
        isA<ApiTimeoutException>().having(
          (error) => error.message,
          'message',
          contains('trop de temps'),
        ),
      ),
    );
  });

  test('converts connection failures to a localized exception', () async {
    final api = ApiClient(
      httpClient: MockClient(
        (_) => Future<http.Response>.error(
          http.ClientException('connection refused'),
        ),
      ),
    );
    addTearDown(api.close);

    await expectLater(
      api.get('/unavailable'),
      throwsA(isA<ApiNetworkException>()),
    );
  });

  test('adds a stored token to protected requests', () async {
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer secure-token');
      return http.Response('{}', 200);
    });
    final api = ApiClient(
      httpClient: client,
      tokenProvider: () async => 'secure-token',
    );
    addTearDown(api.close);

    await api.get('/protected');
  });

  test('does not request or send a token for the login endpoint', () async {
    var tokenReads = 0;
    final client = MockClient((request) async {
      expect(
        request.headers.keys.any((key) => key.toLowerCase() == 'authorization'),
        isFalse,
      );
      return http.Response('{}', 200);
    });
    final api = ApiClient(
      httpClient: client,
      tokenProvider: () async {
        tokenReads++;
        return 'secure-token';
      },
    );
    addTearDown(api.close);

    await api.post('/auth/login', {'username': 'admin', 'password': 'secret'});

    expect(tokenReads, 0);
  });

  test('handles simultaneous unauthorized responses once', () async {
    var logoutCalls = 0;
    final logoutCompleter = Completer<void>();
    final client = MockClient(
      (_) async => http.Response(
        '{"message":"Session expirée."}',
        401,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    final api = ApiClient(
      httpClient: client,
      tokenProvider: () async => 'secure-token',
      onUnauthorized: () {
        logoutCalls++;
        return logoutCompleter.future;
      },
    );
    addTearDown(api.close);

    final first = expectLater(
      api.get('/protected/one'),
      throwsA(isA<ApiUnauthorizedException>()),
    );
    final second = expectLater(
      api.get('/protected/two'),
      throwsA(isA<ApiUnauthorizedException>()),
    );
    await Future<void>.delayed(Duration.zero);
    expect(logoutCalls, 1);
    logoutCompleter.complete();
    await Future.wait([first, second]);
  });

  test('rejects malformed JSON responses', () async {
    final api = ApiClient(
      httpClient: MockClient((_) async => http.Response('not-json', 200)),
    );
    addTearDown(api.close);

    await expectLater(
      api.get('/unexpected'),
      throwsA(isA<ApiFormatException>()),
    );
  });
}
