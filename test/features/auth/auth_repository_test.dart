import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';
import 'package:estem_admin_app/features/auth/data/auth_repository.dart';
import 'package:estem_admin_app/features/auth/models/user_session.dart';

import '../../helpers/auth_test_helpers.dart';

http.Response _jsonResponse(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  test('student session accepts a profile without a filière', () {
    final profile = makeTestProfile('STUDENT')..['filiere'] = null;

    final session = UserSession.fromProfileJson(
      profile,
      accessToken: 'student.jwt',
    );

    expect(session.filiere, isNull);
  });

  group('AuthRepository.login', () {
    for (final role in ['ADMIN', 'PROFESSEUR', 'STUDENT']) {
      test(
        'authenticates $role using the profile returned by /auth/me',
        () async {
          const token = 'header.payload.signature';
          final tokenStore = MemoryTokenStore();
          final client = MockClient((request) async {
            if (request.method == 'POST') {
              expect(request.url.path, '/auth/login');
              expect(jsonDecode(request.body), {
                'username': 'login.username',
                'password': 'secret',
              });
              expect(
                request.headers.keys.any(
                  (key) => key.toLowerCase() == 'authorization',
                ),
                isFalse,
              );
              return _jsonResponse(makeTestLoginResponse(role: role));
            }

            expect(request.method, 'GET');
            expect(request.url.path, '/auth/me');
            expect(request.headers['Authorization'], 'Bearer $token');
            return _jsonResponse(makeTestProfile(role));
          });
          final apiClient = ApiClient(
            httpClient: client,
            tokenProvider: tokenStore.readToken,
          );
          addTearDown(apiClient.close);
          final repository = AuthRepository(
            apiClient: apiClient,
            tokenStore: tokenStore,
          );

          final user = await repository.login('login.username', 'secret');

          expect(user, isA<UserSession>());
          expect(user.role, role);
          expect(user.accessToken, token);
          expect(user.username, isNot('login.username'));
          expect(tokenStore.token, token);
          if (role == 'ADMIN') {
            expect(user.idUser, 12);
            expect(user.nomComplet, 'Salma El Amrani');
          } else if (role == 'PROFESSEUR') {
            expect(user.idUser, 34);
            expect(user.nomComplet, 'Youssef Bennani');
          } else {
            expect(user.idUser, 87);
            expect(user.nomComplet, 'Meryem Alaoui');
            expect(user.filiere?.codeFiliere, 'SDDI');
            expect(user.filiere?.nomFiliere, 'Sciences de Données');
          }
        },
      );
    }

    test('rejects invalid credentials without storing a token', () async {
      final tokenStore = MemoryTokenStore();
      final apiClient = ApiClient(
        httpClient: MockClient(
          (_) async => _jsonResponse({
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

    test(
      'rejects unknown /auth/me roles and removes the saved token',
      () async {
        final tokenStore = MemoryTokenStore();
        final apiClient = ApiClient(
          httpClient: MockClient((request) async {
            if (request.method == 'POST') {
              return _jsonResponse(makeTestLoginResponse());
            }
            return _jsonResponse(makeTestProfile('PARENT'));
          }),
          tokenProvider: tokenStore.readToken,
        );
        addTearDown(apiClient.close);
        final repository = AuthRepository(
          apiClient: apiClient,
          tokenStore: tokenStore,
        );

        await expectLater(
          repository.login('admin', 'secret'),
          throwsA(
            isA<UnsupportedUserRoleException>().having(
              (error) => error.message,
              'message',
              contains('PARENT'),
            ),
          ),
        );
        expect(tokenStore.token, isNull);
      },
    );

    test('removes the token when profile loading fails after login', () async {
      final tokenStore = MemoryTokenStore();
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (request.method == 'POST') {
            return _jsonResponse(makeTestLoginResponse());
          }
          return _jsonResponse({
            'message': 'Session invalide.',
          }, statusCode: 401);
        }),
        tokenProvider: tokenStore.readToken,
      );
      addTearDown(apiClient.close);
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStore: tokenStore,
      );

      await expectLater(
        repository.login('admin', 'secret'),
        throwsA(isA<ApiUnauthorizedException>()),
      );
      expect(tokenStore.token, isNull);
    });

    test('rejects a successful response without an access token', () async {
      final tokenStore = MemoryTokenStore();
      final apiClient = ApiClient(
        httpClient: MockClient(
          (_) async => _jsonResponse({'success': true, 'role': 'ADMIN'}),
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
    test('returns null without a request when no token exists', () async {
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
    });

    for (final role in ['ADMIN', 'PROFESSEUR', 'STUDENT']) {
      test('restores a $role session from GET /auth/me', () async {
        const token = 'stored.jwt';
        final tokenStore = MemoryTokenStore(token);
        final apiClient = ApiClient(
          httpClient: MockClient((request) async {
            expect(request.method, 'GET');
            expect(request.url.path, '/auth/me');
            expect(request.headers['Authorization'], 'Bearer $token');
            return _jsonResponse(makeTestProfile(role));
          }),
          tokenProvider: tokenStore.readToken,
        );
        addTearDown(apiClient.close);
        final repository = AuthRepository(
          apiClient: apiClient,
          tokenStore: tokenStore,
        );

        final user = await repository.restoreSession();

        expect(user?.role, role);
        expect(user?.accessToken, token);
        expect(tokenStore.token, token);
      });
    }

    for (final statusCode in [401, 403]) {
      test(
        'clears a token rejected by /auth/me with HTTP $statusCode',
        () async {
          final tokenStore = MemoryTokenStore('invalid.jwt');
          final apiClient = ApiClient(
            httpClient: MockClient(
              (_) async => _jsonResponse({
                'message': 'Session invalide.',
              }, statusCode: statusCode),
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
        },
      );
    }

    test('clears tokens for unsupported roles', () async {
      final tokenStore = MemoryTokenStore('stored.jwt');
      final apiClient = ApiClient(
        httpClient: MockClient(
          (_) async => _jsonResponse(makeTestProfile('PARENT')),
        ),
        tokenProvider: tokenStore.readToken,
      );
      addTearDown(apiClient.close);
      final repository = AuthRepository(
        apiClient: apiClient,
        tokenStore: tokenStore,
      );

      await expectLater(
        repository.restoreSession(),
        throwsA(isA<UnsupportedUserRoleException>()),
      );
      expect(tokenStore.token, isNull);
    });

    test(
      'keeps the token when session validation is temporarily unavailable',
      () async {
        final tokenStore = MemoryTokenStore('stored.jwt');
        final apiClient = ApiClient(
          httpClient: MockClient(
            (_) => Future<http.Response>.error(http.ClientException('offline')),
          ),
          tokenProvider: tokenStore.readToken,
        );
        addTearDown(apiClient.close);
        final repository = AuthRepository(
          apiClient: apiClient,
          tokenStore: tokenStore,
        );

        await expectLater(
          repository.restoreSession(),
          throwsA(isA<ApiNetworkException>()),
        );
        expect(tokenStore.token, 'stored.jwt');
      },
    );
  });

  test('logout removes the stored token', () async {
    final tokenStore = MemoryTokenStore('stored.jwt');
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
