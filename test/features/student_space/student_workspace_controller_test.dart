import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/student_space/data/student_workspace_repository.dart';
import 'package:estem_admin_app/features/student_space/presentation/student_workspace_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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
  test(
    'loads and filters personal data, caches it and refreshes on request',
    () async {
      final calls = <String, int>{};
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          calls.update(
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
      addTearDown(apiClient.close);
      final controller = StudentWorkspaceController(
        repository: StudentWorkspaceRepository(apiClient: apiClient),
      );
      addTearDown(controller.dispose);

      await controller.loadAll();
      expect(controller.modules, hasLength(2));
      expect(controller.notes, hasLength(2));
      expect(controller.average?.moyenne, 15.5);
      expect(controller.ranking?.rang, 2);

      controller.setModuleSearchQuery('bases');
      expect(controller.filteredModules.map((module) => module.idModule), [22]);
      controller.setNoteSearchQuery('spring');
      expect(controller.filteredNotes.map((note) => note.idNote), [305]);
      controller.setNoteSearchQuery('');
      controller.setModuleFilter(22);
      expect(controller.filteredNotes.map((note) => note.idNote), [306]);

      await controller.loadAll();
      expect(calls.values, everyElement(1));
      await controller.refreshAll();
      expect(calls.values, everyElement(2));
    },
  );

  test(
    'keeps API errors visible and handles an unavailable personal rank',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          return switch (request.url.path) {
            '/students/me/modules' => _json({
              'message': 'Modules indisponibles',
            }, statusCode: 500),
            '/students/me/notes' => _json([]),
            '/students/me/moyenne' => _json({
              'idStudent': 87,
              'nomComplet': 'Meryem Alaoui',
              'moyenne': 0.0,
              'statut': 'Ajourné',
            }),
            '/students/me/classement' => _json({
              'message': 'Rang introuvable',
            }, statusCode: 404),
            _ => fail('Unexpected endpoint: ${request.url.path}'),
          };
        }),
      );
      addTearDown(apiClient.close);
      final controller = StudentWorkspaceController(
        repository: StudentWorkspaceRepository(apiClient: apiClient),
      );
      addTearDown(controller.dispose);

      await controller.loadAll();

      expect(controller.modulesError, 'Modules indisponibles');
      expect(controller.modules, isEmpty);
      expect(controller.notesError, isNull);
      expect(controller.average?.moyenne, 0);
      expect(controller.ranking, isNull);
      expect(controller.rankingUnavailable, isTrue);
      expect(controller.rankingError, isNull);
    },
  );
}
