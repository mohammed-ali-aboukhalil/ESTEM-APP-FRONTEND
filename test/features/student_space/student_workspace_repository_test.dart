import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';
import 'package:estem_admin_app/features/student_space/data/student_workspace_repository.dart';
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
    'requests only personal read routes with the current bearer token',
    () async {
      final paths = <String>[];
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          paths.add(request.url.path);
          expect(request.method, 'GET');
          expect(request.headers['Authorization'], 'Bearer student.jwt');
          return switch (request.url.path) {
            '/students/me/modules' => _json([_module]),
            '/students/me/notes' => _json([_note]),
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
        tokenProvider: () async => 'student.jwt',
      );
      addTearDown(apiClient.close);
      final repository = StudentWorkspaceRepository(apiClient: apiClient);

      final modules = await repository.getMyModules();
      final notes = await repository.getMyNotes();
      final average = await repository.getMyAverage();
      final ranking = await repository.getMyRanking();

      expect(modules.single.nomProfesseur, 'Benali');
      expect(notes.single.nomModule, 'Spring Boot REST');
      expect(average.moyenne, 15.5);
      expect(average.statut, 'Admis');
      expect(ranking.idStudent, 87);
      expect(ranking.moyenne, 15.5);
      expect(ranking.rang, 2);
      expect(paths, [
        '/students/me/modules',
        '/students/me/notes',
        '/students/me/moyenne',
        '/students/me/classement',
      ]);
    },
  );

  test('accepts empty personal lists and nullable module metadata', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        return switch (request.url.path) {
          '/students/me/modules' => _json([
            {
              'idModule': 23,
              'nomModule': 'Communication',
              'coefficient': 1.0,
              'idFiliere': null,
              'nomFiliere': null,
              'idProfesseur': null,
              'nomProfesseur': null,
            },
          ]),
          '/students/me/notes' => _json([]),
          _ => fail('Unexpected endpoint: ${request.url.path}'),
        };
      }),
    );
    addTearDown(apiClient.close);
    final repository = StudentWorkspaceRepository(apiClient: apiClient);

    final modules = await repository.getMyModules();
    final notes = await repository.getMyNotes();

    expect(modules.single.nomModule, 'Communication');
    expect(modules.single.nomFiliere, isNull);
    expect(modules.single.nomProfesseur, isNull);
    expect(notes, isEmpty);
  });

  test('rejects malformed personal response shapes', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/students/me/modules') return _json({});
        return _json({'idStudent': 87, 'moyenne': 15.5});
      }),
    );
    addTearDown(apiClient.close);
    final repository = StudentWorkspaceRepository(apiClient: apiClient);

    await expectLater(
      repository.getMyModules(),
      throwsA(isA<ApiFormatException>()),
    );
    await expectLater(
      repository.getMyRanking(),
      throwsA(isA<ApiFormatException>()),
    );
  });
}
