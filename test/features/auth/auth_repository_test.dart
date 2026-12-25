import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';
import 'package:estem_admin_app/features/auth/data/auth_repository.dart';

import '../../helpers/auth_test_helpers.dart';

http.Response _jsonResponse(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  group('AuthRepository.login', () {
    test('accepts ADMIN and stores only the access token', () async {
      const token = 'header.payload.signature';
      final tokenStore = MemoryTokenStore('old.token.value');
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/auth/login');
        expect(jsonDecode(request.body), {
          'username': 'admin',
          'password': 'secret',
        });
        expect(
          request.headers.keys.any(
            (key) => key.toLowerCase() == 'authorization',
          ),
          isFalse,
        );
        return _jsonResponse({
          'success': true,
          'idUser': 7,
          'username': 'admin',
          'nomComplet': 'Administrateur',
          'role': 'ADMIN',
          'accessToken': token,
          'tokenType': 'Bearer',
          'expiresIn': 1800,
        });
      });
      final apiClient = ApiClient(httpClient: client);
      addTearDown(apiClient.close);
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStore: tokenStore,
      );

      final user = await repository.login('admin', 'secret');

      expect(user.idUser, 7);
      expect(user.username, 'admin');
      expect(user.nomComplet, 'Administrateur');
      expect(user.role, 'ADMIN');
      expect(tokenStore.token, token);
    });

    test('rejects invalid credentials', () async {
      final tokenStore = MemoryTokenStore();
      final apiClient = ApiClient(
        httpClient: MockClient(
          (_) async => _jsonResponse({
            'success': false,
            'message': 'Identifiants incorrects.',
          }, statusCode: 401),
        ),
      );
      addTearDown(apiClient.close);
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStore: tokenStore,
      );

      await expectLater(
        repository.login('admin', 'incorrect'),
        throwsA(isA<ApiUnauthorizedException>()),
      );
      expect(tokenStore.token, isNull);
    });

    test('rejects non-admin users without storing their token', () async {
      final tokenStore = MemoryTokenStore();
      final apiClient = ApiClient(
        httpClient: MockClient(
          (_) async => _jsonResponse({
            'success': true,
            'idUser': 8,
            'username': 'prof',
            'nomComplet': 'Professeur',
            'role': 'PROFESSEUR',
            'accessToken': 'header.payload.signature',
            'tokenType': 'Bearer',
            'expiresIn': 1800,
          }),
        ),
      );
      addTearDown(apiClient.close);
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStore: tokenStore,
      );

      await expectLater(
        repository.login('prof', 'secret'),
        throwsA(isA<ApiForbiddenException>()),
      );
      expect(tokenStore.token, isNull);
    });

    test('rejects a successful response without an access token', () async {
      final tokenStore = MemoryTokenStore();
      final apiClient = ApiClient(
        httpClient: MockClient(
          (_) async => _jsonResponse({
            'success': true,
            'idUser': 7,
            'username': 'admin',
            'nomComplet': 'Administrateur',
            'role': 'ADMIN',
            'tokenType': 'Bearer',
            'expiresIn': 1800,
          }),
        ),
      );
      addTearDown(apiClient.close);
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStore: tokenStore,
      );

      await expectLater(
        repository.login('admin', 'secret'),
        throwsA(isA<ApiFormatException>()),
      );
      expect(tokenStore.token, isNull);
    });
  });

  group('AuthRepository.restoreSession', () {
    test(
      'returns null without making a request when no token exists',
      () async {
        final tokenStore = MemoryTokenStore();
        final apiClient = ApiClient(
          httpClient: MockClient((_) async {
            fail('Aucun appel réseau n’est attendu sans token.');
          }),
        );
        addTearDown(apiClient.close);
        final repository = AuthRepository(
          apiClient: apiClient,
          tokenStore: tokenStore,
        );

        expect(await repository.restoreSession(), isNull);
      },
    );

    test('discards malformed or expired tokens without a request', () async {
      final tokenStore = MemoryTokenStore(
        makeTestJwt(
          expiresAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 - 1,
        ),
      );
      final apiClient = ApiClient(
        httpClient: MockClient((_) async {
          fail('Un token expiré ne doit pas être envoyé.');
        }),
      );
      addTearDown(apiClient.close);
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStore: tokenStore,
      );

      expect(await repository.restoreSession(), isNull);
      expect(tokenStore.token, isNull);
      expect(tokenStore.deleteCount, 1);
    });

    test('discards a token that is not a JWT', () async {
      final tokenStore = MemoryTokenStore('not-a-jwt');
      final apiClient = ApiClient(
        httpClient: MockClient((_) async {
          fail('Un token mal formé ne doit pas être envoyé.');
        }),
      );
      addTearDown(apiClient.close);
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStore: tokenStore,
      );

      expect(await repository.restoreSession(), isNull);
      expect(tokenStore.token, isNull);
      expect(tokenStore.deleteCount, 1);
    });

    test('remotely validates and restores an unexpired ADMIN token', () async {
      final token = makeTestJwt(username: 'admin', userId: 7);
      final tokenStore = MemoryTokenStore(token);
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/students/stats');
          expect(request.headers['Authorization'], 'Bearer $token');
          return _jsonResponse({
            'totalEtudiants': 3,
            'nombreAdmis': 2,
            'tauxReussitePourcent': 66.67,
            'moyenneGenerale': 12.5,
          });
        }),
        tokenProvider: tokenStore.readToken,
      );
      addTearDown(apiClient.close);
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStore: tokenStore,
      );

      final user = await repository.restoreSession();

      expect(user?.idUser, 7);
      expect(user?.username, 'admin');
      expect(user?.role, 'ADMIN');
      expect(tokenStore.deleteCount, 0);
    });

    test('clears a token rejected by the backend with HTTP 401', () async {
      final tokenStore = MemoryTokenStore(makeTestJwt());
      final apiClient = ApiClient(
        httpClient: MockClient(
          (_) async =>
              _jsonResponse({'message': 'Token invalide.'}, statusCode: 401),
        ),
        tokenProvider: tokenStore.readToken,
      );
      addTearDown(apiClient.close);
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStore: tokenStore,
      );

      expect(await repository.restoreSession(), isNull);
      expect(tokenStore.token, isNull);
      expect(tokenStore.deleteCount, 1);
    });
  });

  test('logout removes the stored token', () async {
    final tokenStore = MemoryTokenStore('header.payload.signature');
    final apiClient = ApiClient(
      httpClient: MockClient((_) async => _jsonResponse({})),
    );
    addTearDown(apiClient.close);
    final repository = AuthRepository(
      apiClient: apiClient,
      tokenStore: tokenStore,
    );

    await repository.logout();

    expect(tokenStore.token, isNull);
    expect(tokenStore.deleteCount, 1);
  });
}
