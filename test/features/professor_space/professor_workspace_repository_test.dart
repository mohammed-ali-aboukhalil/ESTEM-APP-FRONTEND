import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';
import 'package:estem_admin_app/features/notes/models/note_requests.dart';
import 'package:estem_admin_app/features/professor_space/data/professor_workspace_repository.dart';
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
  test(
    'loads the professor-owned modules with the exact ModuleResponse shape',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/professeurs/me/modules');
          return _json([_module]);
        }),
      );
      addTearDown(apiClient.close);
      final repository = ProfessorWorkspaceRepository(apiClient: apiClient);

      final modules = await repository.getMyModules();

      expect(modules, hasLength(1));
      expect(modules.single.idModule, 21);
      expect(modules.single.nomModule, 'Spring Boot REST');
      expect(modules.single.coefficient, 3);
      expect(modules.single.idFiliere, 4);
      expect(modules.single.idProfesseur, 12);
    },
  );

  test('accepts empty personal module and student lists', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        return _json([]);
      }),
    );
    addTearDown(apiClient.close);
    final repository = ProfessorWorkspaceRepository(apiClient: apiClient);

    expect(await repository.getMyModules(), isEmpty);
    expect(await repository.getMyStudents(), isEmpty);
  });

  test('loads only the fields in StudentDirectoryResponse', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/professeurs/me/etudiants');
        return _json([_student]);
      }),
    );
    addTearDown(apiClient.close);
    final repository = ProfessorWorkspaceRepository(apiClient: apiClient);

    final students = await repository.getMyStudents();

    expect(students, hasLength(1));
    expect(students.single.idStudent, 87);
    expect(students.single.fullName, 'Meryem Alaoui');
    expect(students.single.filiere.codeFiliere, 'SDDI');
    expect(students.single.filiere.nomFiliere, 'Sciences de Données');
  });

  test('loads the exact NoteResponse fields from GET /notes/mine', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/notes/mine');
        return _json([_note]);
      }),
    );
    addTearDown(apiClient.close);
    final repository = ProfessorWorkspaceRepository(apiClient: apiClient);

    final notes = await repository.getMyNotes();

    expect(notes.single.idNote, 305);
    expect(notes.single.nomCompletStudent, 'Meryem Alaoui');
    expect(notes.single.nomModule, 'Spring Boot REST');
    expect(notes.single.valeur, 16.5);
    expect(notes.single.dateExamen, DateTime(2025, 11, 20));
  });

  test('sends exact note request fields to the existing note routes', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        final body = jsonDecode(request.body);
        expect(body, {
          'valeur': 16.5,
          'dateExamen': '2025-11-20',
          'idStudent': 87,
          'idModule': 21,
        });
        if (request.method == 'POST') {
          expect(request.url.path, '/notes');
          return _json(_note, statusCode: 201);
        }
        expect(request.method, 'PUT');
        expect(request.url.path, '/notes/305');
        return _json(_note);
      }),
    );
    addTearDown(apiClient.close);
    final repository = ProfessorWorkspaceRepository(apiClient: apiClient);
    const createRequest = NoteCreateRequest(
      valeur: 16.5,
      dateExamen: '2025-11-20',
      idStudent: 87,
      idModule: 21,
    );

    expect((await repository.createNote(createRequest)).idNote, 305);
    expect(
      (await repository.updateNote(
        305,
        const NoteUpdateRequest(
          valeur: 16.5,
          dateExamen: '2025-11-20',
          idStudent: 87,
          idModule: 21,
        ),
      )).idNote,
      305,
    );
  });

  test('deletes a note and surfaces backend authorization errors', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.path, '/notes/305');
        return http.Response(
          '{"message":"Module non autorisé."}',
          403,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    addTearDown(apiClient.close);
    final repository = ProfessorWorkspaceRepository(apiClient: apiClient);

    await expectLater(
      repository.deleteNote(305),
      throwsA(isA<ApiForbiddenException>()),
    );
  });

  test('surfaces HTTP failures and rejects invalid response shapes', () async {
    var statusCode = 500;
    Object body = {'message': 'Service indisponible'};
    final apiClient = ApiClient(
      httpClient: MockClient((_) async => _json(body, statusCode: statusCode)),
    );
    addTearDown(apiClient.close);
    final repository = ProfessorWorkspaceRepository(apiClient: apiClient);

    await expectLater(
      repository.getMyModules(),
      throwsA(isA<ApiServerException>()),
    );
    statusCode = 200;
    body = {'unexpected': true};
    await expectLater(
      repository.getMyStudents(),
      throwsA(isA<ApiFormatException>()),
    );
  });
}
