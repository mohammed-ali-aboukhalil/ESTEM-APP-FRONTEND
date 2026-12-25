import 'dart:async';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/modules/data/module_repository.dart';
import 'package:estem_admin_app/features/notes/data/note_repository.dart';
import 'package:estem_admin_app/features/notes/presentation/note_controller.dart';
import 'package:estem_admin_app/features/students/data/student_repository.dart';
import 'package:estem_admin_app/screens/notes_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows a loading indicator while notes are loading', (
    tester,
  ) async {
    final pendingNotes = Completer<http.Response>();
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/notes') return pendingNotes.future;
        return http.Response('[]', 200);
      }),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    pendingNotes.complete(http.Response('[]', 200));
    await tester.pumpAndSettle();
    expect(find.text('Aucune note disponible.'), findsOneWidget);
  });

  testWidgets('shows actual note data and searches locally', (tester) async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        return switch (request.url.path) {
          '/notes' => http.Response(
            '[{"idNote":22,"valeur":15.5,"dateExamen":"2026-04-30",'
            '"idStudent":17,"nomCompletStudent":"Sara Ali",'
            '"idModule":8,"nomModule":"Algorithms"}]',
            200,
          ),
          '/students' => http.Response('[]', 200),
          '/modules' => http.Response('[]', 200),
          _ => fail('Unexpected endpoint: ${request.url.path}'),
        };
      }),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    expect(find.text('Sara Ali'), findsOneWidget);
    expect(find.text('Algorithms'), findsOneWidget);
    expect(find.textContaining('15,5 / 20'), findsOneWidget);
    expect(find.textContaining('30/04/2026'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'unknown');
    await tester.pumpAndSettle();
    expect(find.text('Aucune note ne correspond aux filtres.'), findsOneWidget);
  });

  testWidgets('shows load errors, retries, and then displays an empty state', (
    tester,
  ) async {
    var noteRequestCount = 0;
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/notes') {
          noteRequestCount++;
          if (noteRequestCount == 1) {
            return http.Response('{"message":"Service indisponible"}', 500);
          }
        }
        return http.Response('[]', 200);
      }),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    expect(find.text('Service indisponible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(noteRequestCount, 2);
    expect(find.text('Aucune note disponible.'), findsOneWidget);
  });

  testWidgets('the note form shows required-field validation', (tester) async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        return switch (request.url.path) {
          '/notes' => http.Response('[]', 200),
          '/students' => http.Response(
            '[{"idStudent":17,"username":"sara17","firstNameStudent":"Sara",'
            '"lastNameStudent":"Ali","emailStudent":"sara@example.test",'
            '"filiere":{"idFiliere":4,"codeFiliere":"GI",'
            '"nomFiliere":"Informatique"}}]',
            200,
          ),
          '/modules' => http.Response(
            '[{"idModule":8,"nomModule":"Algorithms","coefficient":2,'
            '"idFiliere":4,"nomFiliere":"Informatique",'
            '"idProfesseur":12,"nomProfesseur":"Ali"}]',
            200,
          ),
          _ => fail('Unexpected endpoint: ${request.url.path}'),
        };
      }),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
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
  });
}

NoteController _controller(ApiClient apiClient) {
  return NoteController(
    noteRepository: NoteRepository(apiClient: apiClient),
    studentRepository: StudentRepository(apiClient: apiClient),
    moduleRepository: ModuleRepository(apiClient: apiClient),
  );
}

Widget _app(NoteController controller) {
  return ChangeNotifierProvider.value(
    value: controller,
    child: const MaterialApp(home: NotesScreen()),
  );
}
