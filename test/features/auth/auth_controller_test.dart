import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:estem_admin_app/app/routes.dart';
import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/auth/data/auth_repository.dart';
import 'package:estem_admin_app/features/auth/presentation/auth_controller.dart';

import '../../helpers/auth_test_helpers.dart';

http.Response _jsonResponse(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  for (final role in ['ADMIN', 'PROFESSEUR', 'STUDENT']) {
    test('successful $role login updates the authenticated session', () async {
      final tokenStore = MemoryTokenStore();
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (request.method == 'POST') {
            return _jsonResponse(makeTestLoginResponse(role: role));
          }
          expect(request.url.path, '/auth/me');
          return _jsonResponse(makeTestProfile(role));
        }),
        tokenProvider: tokenStore.readToken,
      );
      addTearDown(apiClient.close);
      final controller = AuthController(
        repository: AuthRepository(
          apiClient: apiClient,
          tokenStore: tokenStore,
        ),
      );
      addTearDown(controller.dispose);

      expect(await controller.login('login.username', 'secret'), isTrue);
      expect(controller.status, AuthStatus.authenticated);
      expect(controller.isAuthenticated, isTrue);
      expect(controller.userSession?.role, role);
      expect(tokenStore.token, 'header.payload.signature');
    });
  }

  test('login failure is exposed by the controller', () async {
    final tokenStore = MemoryTokenStore();
    final apiClient = ApiClient(
      httpClient: MockClient(
        (_) async => _jsonResponse({
          'message': 'Identifiants incorrects.',
        }, statusCode: 401),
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

  test(
    'unknown role is reported clearly and leaves no authenticated session',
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
      final controller = AuthController(
        repository: AuthRepository(
          apiClient: apiClient,
          tokenStore: tokenStore,
        ),
      );
      addTearDown(controller.dispose);

      expect(await controller.login('admin', 'secret'), isFalse);
      expect(controller.status, AuthStatus.unauthenticated);
      expect(controller.errorMessage, contains('PARENT'));
      expect(tokenStore.token, isNull);
    },
  );

  test('concurrent logout requests clear the token once', () async {
    final tokenStore = MemoryTokenStore('stored.jwt');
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
    expect(controller.userSession, isNull);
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
    expect(find.text('Espace ESTEM'), findsOneWidget);

    router.go(AppRoutes.students);
    await tester.pumpAndSettle();

    expect(find.text('Espace ESTEM'), findsOneWidget);
    expect(find.text('Gestion des Étudiants'), findsNothing);
  });

  for (final role in ['ADMIN', 'PROFESSEUR', 'STUDENT']) {
    testWidgets('$role can only navigate within its own role space', (
      tester,
    ) async {
      final tokenStore = MemoryTokenStore(makeTestJwt(role: role));
      final authApiClient = ApiClient(
        httpClient: MockClient(
          (_) async => _jsonResponse(makeTestProfile(role)),
        ),
        tokenProvider: tokenStore.readToken,
      );
      final controller = AuthController(
        repository: AuthRepository(
          apiClient: authApiClient,
          tokenStore: tokenStore,
        ),
      );
      await controller.initialize();
      expect(controller.userSession?.role, role);

      final routeApiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (request.url.path == '/students/stats') {
            return _jsonResponse({
              'totalEtudiants': 0,
              'nombreAdmis': 0,
              'tauxReussitePourcent': 0,
              'moyenneGenerale': 0,
            });
          }
          if (request.url.path == '/students/me/modules' ||
              request.url.path == '/students/me/notes') {
            return _jsonResponse([]);
          }
          if (request.url.path == '/students/me/moyenne') {
            return _jsonResponse({
              'idStudent': 87,
              'nomComplet': 'Meryem Alaoui',
              'moyenne': 15.5,
              'statut': 'Admis',
            });
          }
          if (request.url.path == '/students/me/classement') {
            return _jsonResponse({'idStudent': 87, 'moyenne': 15.5, 'rang': 2});
          }
          return _jsonResponse([]);
        }),
        tokenProvider: tokenStore.readToken,
      );
      final router = createAppRouter(controller, apiClient: routeApiClient);
      addTearDown(router.dispose);
      addTearDown(controller.dispose);
      addTearDown(authApiClient.close);
      addTearDown(routeApiClient.close);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthController>.value(
          value: controller,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final home = AppRoutes.homeForRole(role)!;
      expect(router.routeInformationProvider.value.uri.path, home);
      if (role == 'ADMIN') {
        expect(find.text('Tableau de bord'), findsOneWidget);
        router.go(AppRoutes.professorDashboard);
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, home);
        for (final route in [
          ...AppRoutes.professorRoutes,
          ...AppRoutes.studentRoutes,
        ]) {
          router.go(route);
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, home);
        }
      } else if (role == 'PROFESSEUR') {
        for (final route in [
          AppRoutes.professorModules,
          AppRoutes.professorStudents,
          AppRoutes.professorNotes,
          AppRoutes.professorProfile,
        ]) {
          router.go(route);
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, route);
          if (route == AppRoutes.professorProfile) {
            await tester.drag(find.byType(ListView), const Offset(0, -500));
            await tester.pumpAndSettle();
            expect(find.text('youssef@example.test'), findsOneWidget);
            expect(find.text('Informatique'), findsOneWidget);
          }
        }
        for (final route in [
          ...AppRoutes.studentRoutes,
          AppRoutes.dashboard,
          AppRoutes.students,
        ]) {
          router.go(route);
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, home);
        }

        await tester.tap(find.byTooltip('Déconnexion'));
        await tester.pumpAndSettle();
        expect(controller.status, AuthStatus.unauthenticated);
        expect(tokenStore.token, isNull);
        expect(find.text('Espace ESTEM'), findsOneWidget);
      } else {
        for (final route in AppRoutes.studentRoutes) {
          router.go(route);
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, route);
        }
        for (final route in [
          ...AppRoutes.professorRoutes,
          AppRoutes.dashboard,
          AppRoutes.students,
          AppRoutes.notes,
        ]) {
          router.go(route);
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, home);
        }
        router.go(AppRoutes.studentDashboard);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Déconnexion'));
        await tester.pumpAndSettle();
        expect(controller.status, AuthStatus.unauthenticated);
        expect(tokenStore.token, isNull);
        expect(find.text('Espace ESTEM'), findsOneWidget);
      }
    });
  }

  test('restore errors do not mark a session authenticated', () async {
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
