import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/modules/data/module_repository.dart';
import 'package:estem_admin_app/features/notes/data/note_repository.dart';
import 'package:estem_admin_app/features/notes/models/note_requests.dart';
import 'package:estem_admin_app/features/notes/presentation/note_controller.dart';
import 'package:estem_admin_app/features/students/data/student_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _note = {
  'idNote': 22,
  'valeur': 15.5,
  'dateExamen': '2026-04-30',
  'idStudent': 17,
  'nomCompletStudent': 'Sara Ali',
  'idModule': 8,
  'nomModule': 'Algorithms',
};

const _student = {
  'idStudent': 17,
  'username': 'sara17',
  'firstNameStudent': 'Sara',
  'lastNameStudent': 'Ali',
  'emailStudent': 'sara@example.test',
  'filiere': {
    'idFiliere': 4,
    'codeFiliere': 'GI',
    'nomFiliere': 'Informatique',
  },
};

const _module = {
  'idModule': 8,
  'nomModule': 'Algorithms',
  'coefficient': 2.0,
  'idFiliere': 4,
  'nomFiliere': 'Informatique',
  'idProfesseur': 12,
  'nomProfesseur': 'Ali',
};

void main() {
  test(
    'loads notes, student and module data, then searches and filters',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          return switch (request.url.path) {
            '/notes' => http.Response(jsonEncode([_note]), 200),
            '/students' => http.Response(jsonEncode([_student]), 200),
            '/modules' => http.Response(jsonEncode([_module]), 200),
            _ => fail('Unexpected endpoint: ${request.url.path}'),
          };
        }),
      );
      addTearDown(apiClient.close);
      final controller = _controller(apiClient);
      addTearDown(controller.dispose);
      await controller.load();

      expect(controller.notes.single.idNote, 22);
      expect(controller.students.single.fullName, 'Sara Ali');
      expect(controller.modules.single.nomModule, 'Algorithms');
      controller.setSearchQuery('sara');
      expect(controller.filteredNotes.map((note) => note.idNote), [22]);
      controller.setSearchQuery('15.5');
      expect(controller.filteredNotes.map((note) => note.idNote), [22]);

      controller.setStudentFilter(99);
      expect(controller.filteredNotes, isEmpty);
      controller.setStudentFilter(null);
      controller.setModuleFilter(99);
      expect(controller.filteredNotes, isEmpty);
    },
  );

  test('updates note state after create, update and delete', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.method == 'GET') {
          return switch (request.url.path) {
            '/notes' => http.Response(jsonEncode([_note]), 200),
            '/students' => http.Response(jsonEncode([_student]), 200),
            '/modules' => http.Response(jsonEncode([_module]), 200),
            _ => fail('Unexpected endpoint: ${request.url.path}'),
          };
        }
        if (request.method == 'DELETE') return http.Response('', 204);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final idNote = request.method == 'POST' ? 23 : 22;
        return http.Response(
          jsonEncode({
            'idNote': idNote,
            'valeur': body['valeur'],
            'dateExamen': body['dateExamen'],
            'idStudent': body['idStudent'],
            'nomCompletStudent': 'Sara Ali',
            'idModule': body['idModule'],
            'nomModule': 'Algorithms',
          }),
          request.method == 'POST' ? 201 : 200,
        );
      }),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);
    await controller.load();

    await controller.createNote(
      const NoteCreateRequest(
        valeur: 18,
        dateExamen: '2026-05-01',
        idStudent: 17,
        idModule: 8,
      ),
    );
    expect(controller.notes.map((note) => note.idNote), [22, 23]);

    await controller.updateNote(
      22,
      const NoteUpdateRequest(
        valeur: 19,
        dateExamen: '2026-05-02',
        idStudent: 17,
        idModule: 8,
      ),
    );
    expect(controller.notes.first.valeur, 19);

    await controller.deleteNote(23);
    expect(controller.notes.map((note) => note.idNote), [22]);
  });

  test('exposes an API error and retries to an empty notes list', () async {
    var noteRequests = 0;
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/notes') {
          noteRequests++;
          if (noteRequests == 1) {
            return http.Response('{"message":"Service indisponible"}', 500);
          }
          return http.Response('[]', 200);
        }
        return http.Response('[]', 200);
      }),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.errorMessage, 'Service indisponible');
    expect(controller.isLoading, isFalse);

    await controller.refresh();
    expect(controller.errorMessage, isNull);
    expect(controller.notes, isEmpty);
    expect(noteRequests, 2);
  });
}

NoteController _controller(ApiClient apiClient) {
  return NoteController(
    noteRepository: NoteRepository(apiClient: apiClient),
    studentRepository: StudentRepository(apiClient: apiClient),
    moduleRepository: ModuleRepository(apiClient: apiClient),
  );
}
