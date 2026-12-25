import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/notes/models/note_requests.dart';
import 'package:estem_admin_app/features/professor_space/data/professor_workspace_repository.dart';
import 'package:estem_admin_app/features/professor_space/presentation/professor_workspace_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _module = {
  'idModule': 21,
  'nomModule': 'Spring Boot REST',
  'coefficient': 3.0,
  'idFiliere': 4,
  'nomFiliere': 'Sciences de Données',
  'idProfesseur': 12,
  'nomProfesseur': 'Benali',
};

const _student1 = {
  'idStudent': 87,
  'firstNameStudent': 'Meryem',
  'lastNameStudent': 'Alaoui',
  'filiere': {
    'idFiliere': 4,
    'codeFiliere': 'SDDI',
    'nomFiliere': 'Sciences de Données',
  },
};

const _student2 = {
  'idStudent': 88,
  'firstNameStudent': 'Omar',
  'lastNameStudent': 'Amrani',
  'filiere': {
    'idFiliere': 5,
    'codeFiliere': 'GI',
    'nomFiliere': 'Génie Informatique',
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
  test(
    'loads scoped modules, students and notes and filters locally',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          return switch (request.url.path) {
            '/professeurs/me/modules' => _json([_module]),
            '/professeurs/me/etudiants' => _json([_student1, _student2]),
            '/notes/mine' => _json([_note]),
            _ => fail('Unexpected endpoint: ${request.url.path}'),
          };
        }),
      );
      addTearDown(apiClient.close);
      final controller = _controller(apiClient);
      addTearDown(controller.dispose);

      await controller.loadAll();

      expect(controller.modules.single.nomModule, 'Spring Boot REST');
      expect(controller.students, hasLength(2));
      expect(controller.notes.single.idNote, 305);
      expect(controller.filiereOptions, hasLength(2));

      controller.setModuleSearchQuery('spring');
      expect(controller.filteredModules, hasLength(1));
      controller.setModuleSearchQuery('unmatched');
      expect(controller.filteredModules, isEmpty);

      controller.setStudentSearchQuery('meryem');
      expect(controller.filteredStudents.map((student) => student.idStudent), [
        87,
      ]);
      controller.setStudentSearchQuery('');
      controller.setFiliereFilter(5);
      expect(controller.filteredStudents.map((student) => student.idStudent), [
        88,
      ]);

      controller.setNoteSearchQuery('meryem');
      expect(controller.filteredNotes.map((note) => note.idNote), [305]);
      controller.setModuleFilter(99);
      expect(controller.filteredNotes, isEmpty);
    },
  );

  test(
    'keeps endpoint errors separate and retries without fake data',
    () async {
      var moduleCalls = 0;
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (request.url.path == '/professeurs/me/modules') {
            moduleCalls++;
            return moduleCalls == 1
                ? _json({'message': 'Modules indisponibles'}, statusCode: 500)
                : _json([]);
          }
          return _json([]);
        }),
      );
      addTearDown(apiClient.close);
      final controller = _controller(apiClient);
      addTearDown(controller.dispose);

      await controller.loadAll();
      expect(controller.modulesError, 'Modules indisponibles');
      expect(controller.studentsError, isNull);
      expect(controller.notesError, isNull);
      expect(controller.modules, isEmpty);

      await controller.loadModules(force: true);
      expect(controller.modulesError, isNull);
      expect(controller.modules, isEmpty);
      expect(controller.hasLoadedModules, isTrue);
      expect(moduleCalls, 2);
    },
  );

  test('updates note state after mocked create, update and delete', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.method == 'GET') {
          return switch (request.url.path) {
            '/professeurs/me/modules' => _json([_module]),
            '/professeurs/me/etudiants' => _json([_student1]),
            '/notes/mine' => _json([_note]),
            _ => fail('Unexpected endpoint: ${request.url.path}'),
          };
        }
        if (request.method == 'DELETE') return http.Response('', 204);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final idNote = request.method == 'POST' ? 306 : 305;
        return _json({
          'idNote': idNote,
          'valeur': body['valeur'],
          'dateExamen': body['dateExamen'],
          'idStudent': body['idStudent'],
          'nomCompletStudent': 'Meryem Alaoui',
          'idModule': body['idModule'],
          'nomModule': 'Spring Boot REST',
        }, statusCode: request.method == 'POST' ? 201 : 200);
      }),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);
    await controller.loadAll();

    await controller.createNote(
      const NoteCreateRequest(
        valeur: 17,
        dateExamen: '2025-11-21',
        idStudent: 87,
        idModule: 21,
      ),
    );
    expect(controller.notes.map((note) => note.idNote), [305, 306]);

    await controller.updateNote(
      305,
      const NoteUpdateRequest(
        valeur: 18,
        dateExamen: '2025-11-22',
        idStudent: 87,
        idModule: 21,
      ),
    );
    expect(controller.notes.first.valeur, 18);

    await controller.deleteNote(306);
    expect(controller.notes.map((note) => note.idNote), [305]);
  });
}

ProfessorWorkspaceController _controller(ApiClient apiClient) =>
    ProfessorWorkspaceController(
      repository: ProfessorWorkspaceRepository(apiClient: apiClient),
    );
