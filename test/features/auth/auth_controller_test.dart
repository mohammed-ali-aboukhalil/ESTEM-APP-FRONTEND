import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:estem_admin_app/app/routes.dart';
import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/auth/data/auth_repository.dart';
import 'package:estem_admin_app/features/auth/presentation/auth_controller.dart';

import '../../helpers/auth_test_helpers.dart';

void main() {
  test('successful ADMIN login updates authenticated state', () async {
    final tokenStore = MemoryTokenStore();
    final apiClient = ApiClient(
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'success': true,
            'idUser': 7,
            'username': 'admin',
            'nomComplet': 'Administrateur',
            'role': 'ADMIN',
            'accessToken': 'header.payload.signature',
            'tokenType': 'Bearer',
            'expiresIn': 1800,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    addTearDown(apiClient.close);
    final controller = AuthController(
      repository: AuthRepository(apiClient: apiClient, tokenStore: tokenStore),
    );
    addTearDown(controller.dispose);

    expect(await controller.login('admin', 'secret'), isTrue);
    expect(controller.status, AuthStatus.authenticated);
    expect(controller.admin?.nomComplet, 'Administrateur');
    expect(tokenStore.token, 'header.payload.signature');
  });

  test('login failure is exposed by the controller', () async {
    final tokenStore = MemoryTokenStore();
    final apiClient = ApiClient(
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'Identifiants incorrects.'}),
          401,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    addTearDown(apiClient.close);
    final controller = AuthController(
      repository: AuthRepository(apiClient: apiClient, tokenStore: tokenStore),
    );
    addTearDown(controller.dispose);

    expect(await controller.login('admin', 'wrong'), isFalse);
    expect(controller.status, AuthStatus.unauthenticated);
    expect(controller.errorMessage, 'Identifiants incorrects.');
    expect(tokenStore.token, isNull);
  });

  test('concurrent logout requests clear the token once', () async {
    final tokenStore = MemoryTokenStore('header.payload.signature');
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        fail('Aucun appel réseau n’est attendu pour la déconnexion.');
      }),
    );
    addTearDown(apiClient.close);
    final controller = AuthController(
      repository: AuthRepository(apiClient: apiClient, tokenStore: tokenStore),
    );
    addTearDown(controller.dispose);

    await Future.wait([controller.logout(), controller.handleUnauthorized()]);

    expect(controller.status, AuthStatus.unauthenticated);
    expect(tokenStore.token, isNull);
    expect(tokenStore.deleteCount, 1);
  });

  testWidgets('unauthenticated users are redirected from protected routes', (
    tester,
  ) async {
    final tokenStore = MemoryTokenStore();
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        fail('Aucun appel réseau ne doit être fait sans token.');
      }),
    );
    final controller = AuthController(
      repository: AuthRepository(apiClient: apiClient, tokenStore: tokenStore),
    );
    await controller.initialize();
    final router = createAppRouter(controller);
    addTearDown(router.dispose);
    addTearDown(controller.dispose);
    addTearDown(apiClient.close);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: controller,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Espace Administration'), findsOneWidget);

    router.go(AppRoutes.students);
    await tester.pumpAndSettle();

    expect(find.text('Espace Administration'), findsOneWidget);
    expect(find.text('Gestion des Étudiants'), findsNothing);

    router.go(AppRoutes.admins);
    await tester.pumpAndSettle();

    expect(find.text('Espace Administration'), findsOneWidget);
    expect(find.text('Administrateurs'), findsNothing);
  });

  test('restoration errors do not mark a session authenticated', () async {
    final tokenStore = MemoryTokenStore(makeTestJwt());
    final apiClient = ApiClient(
      httpClient: MockClient(
        (_) => Future<http.Response>.error(http.ClientException('offline')),
      ),
      tokenProvider: tokenStore.readToken,
    );
    addTearDown(apiClient.close);
    final controller = AuthController(
      repository: AuthRepository(apiClient: apiClient, tokenStore: tokenStore),
    );
    addTearDown(controller.dispose);

    await controller.initialize();

    expect(controller.status, AuthStatus.restoreUnavailable);
    expect(controller.isAuthenticated, isFalse);
    expect(controller.errorMessage, isNotNull);
    expect(tokenStore.token, isNotNull);
  });
}
