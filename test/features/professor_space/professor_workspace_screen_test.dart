import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/auth/data/auth_repository.dart';
import 'package:estem_admin_app/features/auth/presentation/auth_controller.dart';
import 'package:estem_admin_app/features/professor_space/data/professor_workspace_repository.dart';
import 'package:estem_admin_app/features/professor_space/presentation/professor_workspace_controller.dart';
import 'package:estem_admin_app/screens/professor_dashboard_screen.dart';
import 'package:estem_admin_app/screens/professor_modules_screen.dart';
import 'package:estem_admin_app/screens/professor_notes_screen.dart';
import 'package:estem_admin_app/screens/professor_students_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../helpers/auth_test_helpers.dart';

const _module = {
  'idModule': 21,
  'nomModule': 'Spring Boot REST',
  'coefficient': 3.0,
  'idFiliere': 4,
  'nomFiliere': 'Sciences de Données',
  'idProfesseur': 12,
  'nomProfesseur': 'Benali',
};

const _student = {
  'idStudent': 87,
  'firstNameStudent': 'Meryem',
  'lastNameStudent': 'Alaoui',
  'filiere': {
    'idFiliere': 4,
    'codeFiliere': 'SDDI',
    'nomFiliere': 'Sciences de Données',
  },
};

const _note = {
  'idNote': 305,
  'valeur': 16.5,
  'dateExamen': '2025-11-20',
  'idStudent': 87,
  'nomCompletStudent': 'Meryem Alaoui',
  'idModule': 21,
  'nomModule': 'Spring Boot REST',
};

http.Response _json(Object body, {int statusCode = 200}) => http.Response(
  jsonEncode(body),
  statusCode,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  testWidgets('dashboard displays real counts and welcomes the professor', (
    tester,
  ) async {
    final workspaceApi = ApiClient(
      httpClient: MockClient((request) async {
        return switch (request.url.path) {
          '/professeurs/me/modules' => _json([_module]),
          '/professeurs/me/etudiants' => _json([_student]),
          '/notes/mine' => _json([_note]),
          _ => fail('Unexpected endpoint: ${request.url.path}'),
        };
      }),
    );
    final (auth, authApi) = await _createProfessorAuth();
    final workspace = _controller(workspaceApi);
    addTearDown(workspaceApi.close);
    addTearDown(workspace.dispose);
    addTearDown(authApi.close);
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      _app(const ProfessorDashboardScreen(), workspace, auth),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bienvenue, Youssef Bennani'), findsOneWidget);
    expect(find.text('Modules enseignés'), findsOneWidget);
    expect(find.text('Étudiants accessibles'), findsOneWidget);
    expect(find.text('Notes consultables'), findsOneWidget);
    expect(find.text('1'), findsNWidgets(3));
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Mes modules'), findsOneWidget);
    expect(find.text('Mes étudiants'), findsOneWidget);
    expect(find.text('Mes notes'), findsOneWidget);
  });

  testWidgets(
    'modules screen searches locally and refreshes the personal list',
    (tester) async {
      var moduleCalls = 0;
      final workspaceApi = ApiClient(
        httpClient: MockClient((request) async {
          if (request.url.path == '/professeurs/me/modules') {
            moduleCalls++;
            return _json([
              _module,
              {..._module, 'idModule': 22, 'nomModule': 'Bases de données'},
            ]);
          }
          return fail('Unexpected endpoint: ${request.url.path}');
        }),
      );
      final workspace = _controller(workspaceApi);
      addTearDown(workspaceApi.close);
      addTearDown(workspace.dispose);

      await tester.pumpWidget(_app(const ProfessorModulesScreen(), workspace));
      await tester.pumpAndSettle();
      expect(find.text('Spring Boot REST'), findsOneWidget);
      expect(find.text('Bases de données'), findsOneWidget);
      expect(find.text('Coefficient : 3'), findsNWidgets(2));
      expect(find.text('Filière : Sciences de Données'), findsNWidgets(2));

      await tester.enterText(find.byType(TextField), 'spring');
      await tester.pumpAndSettle();
      expect(find.text('Spring Boot REST'), findsOneWidget);
      expect(find.text('Bases de données'), findsNothing);

      await tester.tap(find.byTooltip('Actualiser les modules'));
      await tester.pumpAndSettle();
      expect(moduleCalls, 2);
    },
  );

  testWidgets('modules screen exposes errors and an empty response', (
    tester,
  ) async {
    var moduleCalls = 0;
    final workspaceApi = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path != '/professeurs/me/modules') {
          return fail('Unexpected endpoint: ${request.url.path}');
        }
        moduleCalls++;
        return moduleCalls == 1
            ? _json({'message': 'Modules indisponibles'}, statusCode: 500)
            : _json([]);
      }),
    );
    final workspace = _controller(workspaceApi);
    addTearDown(workspaceApi.close);
    addTearDown(workspace.dispose);

    await tester.pumpWidget(_app(const ProfessorModulesScreen(), workspace));
    await tester.pumpAndSettle();
    expect(find.text('Modules indisponibles'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(
      find.text('Aucun module ne vous est actuellement attribué.'),
      findsOneWidget,
    );
    expect(moduleCalls, 2);
  });

  testWidgets('students screen searches and filters by available filière', (
    tester,
  ) async {
    final workspaceApi = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path != '/professeurs/me/etudiants') {
          return fail('Unexpected endpoint: ${request.url.path}');
        }
        return _json([
          _student,
          {
            'idStudent': 88,
            'firstNameStudent': 'Omar',
            'lastNameStudent': 'Amrani',
            'filiere': {
              'idFiliere': 5,
              'codeFiliere': 'GI',
              'nomFiliere': 'Génie Informatique',
            },
          },
        ]);
      }),
    );
    final workspace = _controller(workspaceApi);
    addTearDown(workspaceApi.close);
    addTearDown(workspace.dispose);

    await tester.pumpWidget(_app(const ProfessorStudentsScreen(), workspace));
    await tester.pumpAndSettle();
    expect(find.text('Meryem Alaoui'), findsOneWidget);
    expect(find.text('Omar Amrani'), findsOneWidget);
    expect(find.textContaining('Étudiant #87'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'meryem');
    await tester.pumpAndSettle();
    expect(find.text('Meryem Alaoui'), findsOneWidget);
    expect(find.text('Omar Amrani'), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<int?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('GI — Génie Informatique').last);
    await tester.pumpAndSettle();
    expect(find.text('Omar Amrani'), findsOneWidget);
    expect(find.text('Meryem Alaoui'), findsNothing);
  });

  testWidgets('professor can add, update, and confirm deletion of a note', (
    tester,
  ) async {
    Map<String, dynamic>? note;
    var postCount = 0;
    var putCount = 0;
    var deleteCount = 0;
    final workspaceApi = ApiClient(
      httpClient: MockClient((request) async {
        if (request.method == 'GET') {
          return switch (request.url.path) {
            '/professeurs/me/modules' => _json([_module]),
            '/professeurs/me/etudiants' => _json([_student]),
            '/notes/mine' => _json(note == null ? [] : [note]),
            _ => fail('Unexpected endpoint: ${request.url.path}'),
          };
        }
        if (request.method == 'POST') {
          expect(request.url.path, '/notes');
          expect(jsonDecode(request.body), {
            'valeur': 16.5,
            'dateExamen': '2025-11-20',
            'idStudent': 87,
            'idModule': 21,
          });
          postCount++;
          note = _note;
          return _json(_note, statusCode: 201);
        }
        if (request.method == 'PUT') {
          expect(request.url.path, '/notes/305');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['valeur'], 18);
          putCount++;
          note = {..._note, 'valeur': body['valeur']};
          return _json(note!);
        }
        expect(request.method, 'DELETE');
        expect(request.url.path, '/notes/305');
        deleteCount++;
        note = null;
        return http.Response('', 204);
      }),
    );
    final workspace = _controller(workspaceApi);
    addTearDown(workspaceApi.close);
    addTearDown(workspace.dispose);

    await tester.pumpWidget(_app(const ProfessorNotesScreen(), workspace));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter une note'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Sélectionnez un étudiant.'), findsOneWidget);
    expect(find.text('Sélectionnez un module.'), findsOneWidget);
    expect(
      find.text('La note doit être comprise entre 0 et 20.'),
      findsOneWidget,
    );
    expect(find.text('La date d’examen est obligatoire.'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Meryem Alaoui • #87').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spring Boot REST • #21').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '16.5');
    await tester.enterText(find.byType(TextFormField).at(1), '2025-11-20');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(postCount, 1);
    expect(find.text('Meryem Alaoui'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '18');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(putCount, 1);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.textContaining('Voulez-vous vraiment supprimer'),
      findsOneWidget,
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(deleteCount, 0);
    expect(find.text('Meryem Alaoui'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();
    expect(deleteCount, 1);
    expect(
      find.text('Aucune note disponible pour vos modules.'),
      findsOneWidget,
    );
  });
}

ProfessorWorkspaceController _controller(ApiClient apiClient) =>
    ProfessorWorkspaceController(
      repository: ProfessorWorkspaceRepository(apiClient: apiClient),
    );

Widget _app(
  Widget screen,
  ProfessorWorkspaceController workspace, [
  AuthController? auth,
]) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ProfessorWorkspaceController>.value(
        value: workspace,
      ),
      if (auth != null)
        ChangeNotifierProvider<AuthController>.value(value: auth),
    ],
    child: MaterialApp(home: Scaffold(body: screen)),
  );
}

Future<(AuthController, ApiClient)> _createProfessorAuth() async {
  final tokenStore = MemoryTokenStore(makeTestJwt(role: 'PROFESSEUR'));
  final apiClient = ApiClient(
    httpClient: MockClient((_) async => _json(makeTestProfile('PROFESSEUR'))),
    tokenProvider: tokenStore.readToken,
  );
  final controller = AuthController(
    repository: AuthRepository(apiClient: apiClient, tokenStore: tokenStore),
  );
  await controller.initialize();
  return (controller, apiClient);
}
