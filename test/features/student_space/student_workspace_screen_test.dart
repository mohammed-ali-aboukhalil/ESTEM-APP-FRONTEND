import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/auth/data/auth_repository.dart';
import 'package:estem_admin_app/features/auth/presentation/auth_controller.dart';
import 'package:estem_admin_app/features/student_space/data/student_workspace_repository.dart';
import 'package:estem_admin_app/features/student_space/presentation/student_workspace_controller.dart';
import 'package:estem_admin_app/screens/student_average_screen.dart';
import 'package:estem_admin_app/screens/student_dashboard_screen.dart';
import 'package:estem_admin_app/screens/student_modules_screen.dart';
import 'package:estem_admin_app/screens/student_notes_screen.dart';
import 'package:estem_admin_app/screens/student_profile_screen.dart';
import 'package:estem_admin_app/screens/student_ranking_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../helpers/auth_test_helpers.dart';

const _module1 = {
  'idModule': 21,
  'nomModule': 'Spring Boot REST',
  'coefficient': 3.0,
  'idFiliere': 4,
  'nomFiliere': 'Sciences de Données',
  'idProfesseur': 12,
  'nomProfesseur': 'Benali',
};

const _module2 = {
  'idModule': 22,
  'nomModule': 'Bases de données',
  'coefficient': 2.0,
  'idFiliere': 4,
  'nomFiliere': 'Sciences de Données',
  'idProfesseur': 15,
  'nomProfesseur': 'Chraibi',
};

const _note1 = {
  'idNote': 305,
  'valeur': 16.5,
  'dateExamen': '2025-11-20',
  'idStudent': 87,
  'nomCompletStudent': 'Meryem Alaoui',
  'idModule': 21,
  'nomModule': 'Spring Boot REST',
};

const _note2 = {
  'idNote': 306,
  'valeur': 14.0,
  'dateExamen': '2025-11-22',
  'idStudent': 87,
  'nomCompletStudent': 'Meryem Alaoui',
  'idModule': 22,
  'nomModule': 'Bases de données',
};

http.Response _json(Object body, {int statusCode = 200}) => http.Response(
  jsonEncode(body),
  statusCode,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  testWidgets('dashboard uses API counts and the connected student profile', (
    tester,
  ) async {
    final requests = <String, int>{};
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        requests.update(
          request.url.path,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        return switch (request.url.path) {
          '/students/me/modules' => _json([_module1, _module2]),
          '/students/me/notes' => _json([_note1, _note2]),
          '/students/me/moyenne' => _json({
            'idStudent': 87,
            'nomComplet': 'Meryem Alaoui',
            'moyenne': 15.5,
            'statut': 'Admis',
          }),
          '/students/me/classement' => _json({
            'idStudent': 87,
            'moyenne': 15.5,
            'rang': 2,
          }),
          _ => fail('Unexpected endpoint: ${request.url.path}'),
        };
      }),
    );
    final (auth, authApi) = await _createStudentAuth();
    final controller = _controller(apiClient);
    addTearDown(apiClient.close);
    addTearDown(controller.dispose);
    addTearDown(authApi.close);
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      _app(const StudentDashboardScreen(), controller, auth),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bienvenue, Meryem Alaoui'), findsOneWidget);
    expect(find.text('etudiant.alaoui'), findsOneWidget);
    expect(find.text('Sciences de Données'), findsOneWidget);
    expect(find.text('Modules'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Moyenne générale'), findsOneWidget);
    expect(find.text('15,5'), findsOneWidget);
    expect(find.text('Admis'), findsOneWidget);
    expect(find.text('Mon rang'), findsOneWidget);
    expect(find.text('2'), findsNWidgets(3));
    expect(requests.values, everyElement(1));
  });

  testWidgets(
    'modules screen searches locally and refreshes the personal API',
    (tester) async {
      var moduleCalls = 0;
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (request.url.path != '/students/me/modules') {
            return fail('Unexpected endpoint: ${request.url.path}');
          }
          moduleCalls++;
          return _json([_module1, _module2]);
        }),
      );
      final controller = _controller(apiClient);
      addTearDown(apiClient.close);
      addTearDown(controller.dispose);

      await tester.pumpWidget(_app(const StudentModulesScreen(), controller));
      await tester.pumpAndSettle();
      expect(find.text('Spring Boot REST'), findsOneWidget);
      expect(find.text('Coefficient : 3'), findsOneWidget);
      expect(find.text('Professeur : Benali'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'bases');
      await tester.pumpAndSettle();
      expect(find.text('Bases de données'), findsOneWidget);
      expect(find.text('Spring Boot REST'), findsNothing);

      await tester.tap(find.byTooltip('Actualiser les modules'));
      await tester.pumpAndSettle();
      expect(moduleCalls, 2);
    },
  );

  testWidgets(
    'notes can be searched and filtered but have no mutation actions',
    (tester) async {
      final methods = <String>[];
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          methods.add(request.method);
          if (request.url.path != '/students/me/notes') {
            return fail('Unexpected endpoint: ${request.url.path}');
          }
          return _json([_note1, _note2]);
        }),
      );
      final controller = _controller(apiClient);
      addTearDown(apiClient.close);
      addTearDown(controller.dispose);

      await tester.pumpWidget(_app(const StudentNotesScreen(), controller));
      await tester.pumpAndSettle();
      expect(find.text('Spring Boot REST'), findsOneWidget);
      expect(find.text('16,5'), findsOneWidget);
      expect(find.text('Examen : 20/11/2025'), findsOneWidget);
      expect(find.text('Ajouter une note'), findsNothing);
      expect(find.text('Modifier'), findsNothing);
      expect(find.text('Supprimer'), findsNothing);
      expect(find.textContaining('Coefficient'), findsNothing);

      await tester.enterText(find.byType(TextField), 'spring');
      await tester.pumpAndSettle();
      expect(find.text('Spring Boot REST'), findsOneWidget);
      expect(find.text('Bases de données'), findsNothing);
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<int?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bases de données').last);
      await tester.pumpAndSettle();
      expect(find.text('Bases de données'), findsNWidgets(2));
      expect(find.text('Spring Boot REST'), findsNothing);
      expect(methods, everyElement('GET'));
    },
  );

  testWidgets(
    'average, personal ranking and profile show only own response data',
    (tester) async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          return switch (request.url.path) {
            '/students/me/moyenne' => _json({
              'idStudent': 87,
              'nomComplet': 'Meryem Alaoui',
              'moyenne': 15.5,
              'statut': 'Admis',
            }),
            '/students/me/classement' => _json({
              'idStudent': 87,
              'moyenne': 15.5,
              'rang': 2,
            }),
            _ => fail('Unexpected endpoint: ${request.url.path}'),
          };
        }),
      );
      final (auth, authApi) = await _createStudentAuth();
      final controller = _controller(apiClient);
      addTearDown(apiClient.close);
      addTearDown(controller.dispose);
      addTearDown(authApi.close);
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        _app(const StudentAverageScreen(), controller, auth),
      );
      await tester.pumpAndSettle();
      expect(find.text('15,5'), findsOneWidget);
      expect(find.text('Admis'), findsOneWidget);

      await tester.pumpWidget(
        _app(const StudentRankingScreen(), controller, auth),
      );
      await tester.pumpAndSettle();
      expect(find.text('#2'), findsOneWidget);
      expect(find.text('Identifiant étudiant : 87'), findsOneWidget);
      expect(find.text('Autre étudiant'), findsNothing);

      await tester.pumpWidget(
        _app(const StudentProfileScreen(), controller, auth),
      );
      await tester.pumpAndSettle();
      expect(find.text('Meryem Alaoui'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sciences de Données'),
        300,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(find.text('meryem@example.test'), findsOneWidget);
      expect(find.text('Sciences de Données'), findsOneWidget);
    },
  );

  testWidgets('empty lists and unavailable ranking have explicit states', (
    tester,
  ) async {
    var moduleCalls = 0;
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/students/me/modules') {
          moduleCalls++;
          return moduleCalls == 1
              ? _json({'message': 'Modules indisponibles'}, statusCode: 500)
              : _json([]);
        }
        if (request.url.path == '/students/me/classement') {
          return _json({'message': 'Rang introuvable'}, statusCode: 404);
        }
        return fail('Unexpected endpoint: ${request.url.path}');
      }),
    );
    final controller = _controller(apiClient);
    addTearDown(apiClient.close);
    addTearDown(controller.dispose);

    await tester.pumpWidget(_app(const StudentModulesScreen(), controller));
    await tester.pumpAndSettle();
    expect(find.text('Modules indisponibles'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(
      find.text('Aucun module n’est disponible pour votre filière.'),
      findsOneWidget,
    );

    await tester.pumpWidget(_app(const StudentRankingScreen(), controller));
    await tester.pumpAndSettle();
    expect(
      find.text('Votre classement n’est pas disponible pour le moment.'),
      findsOneWidget,
    );
  });
}

StudentWorkspaceController _controller(ApiClient apiClient) =>
    StudentWorkspaceController(
      repository: StudentWorkspaceRepository(apiClient: apiClient),
    );

Future<(AuthController, ApiClient)> _createStudentAuth() async {
  final tokenStore = MemoryTokenStore(makeTestJwt(role: 'STUDENT'));
  final apiClient = ApiClient(
    httpClient: MockClient((_) async => _json(makeTestProfile('STUDENT'))),
    tokenProvider: tokenStore.readToken,
  );
  final controller = AuthController(
    repository: AuthRepository(apiClient: apiClient, tokenStore: tokenStore),
  );
  await controller.initialize();
  return (controller, apiClient);
}

Widget _app(
  Widget screen,
  StudentWorkspaceController workspace, [
  AuthController? auth,
]) => MultiProvider(
  providers: [
    ChangeNotifierProvider<StudentWorkspaceController>.value(value: workspace),
    if (auth != null) ChangeNotifierProvider<AuthController>.value(value: auth),
  ],
  child: MaterialApp(home: Scaffold(body: screen)),
);
