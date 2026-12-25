import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/filieres/data/filiere_repository.dart';
import 'package:estem_admin_app/features/modules/data/module_repository.dart';
import 'package:estem_admin_app/features/modules/models/module_requests.dart';
import 'package:estem_admin_app/features/modules/presentation/module_controller.dart';
import 'package:estem_admin_app/features/professeurs/data/professeur_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('loads modules and related choices then searches by related data', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        return switch (request.url.path) {
          '/modules' => http.Response(
            '[{"idModule":8,"nomModule":"Algorithms","coefficient":2.5,'
            '"idFiliere":7,"nomFiliere":"Data Science",'
            '"idProfesseur":12,"nomProfesseur":"Ali"}]',
            200,
          ),
          '/filieres' => http.Response(
            '[{"idFiliere":7,"codeFiliere":"DS","nomFiliere":"Data Science"}]',
            200,
          ),
          '/professeurs' => http.Response(
            '[{"idProfesseur":12,"username":"prof.sara","nom":"Ali",'
            '"prenom":"Sara","email":"sara@example.test",'
            '"specialite":"Statistics","role":"PROFESSEUR"}]',
            200,
          ),
          _ => fail('Unexpected endpoint: ${request.url.path}'),
        };
      }),
    );
    addTearDown(apiClient.close);
    final controller = ModuleController(
      moduleRepository: ModuleRepository(apiClient: apiClient),
      filiereRepository: FiliereRepository(apiClient: apiClient),
      professeurRepository: ProfesseurRepository(apiClient: apiClient),
    );
    addTearDown(controller.dispose);
    await controller.load();

    expect(controller.modules.single.idModule, 8);
    expect(controller.filieres.single.idFiliere, 7);
    expect(controller.professeurs.single.idProfesseur, 12);
    expect(controller.filiereFor(controller.modules.single)?.codeFiliere, 'DS');
    expect(
      controller.professeurFor(controller.modules.single)?.fullName,
      'Sara Ali',
    );

    controller.setSearchQuery('statistics');
    expect(controller.filteredModules.map((module) => module.idModule), [8]);
    controller.setSearchQuery('coefficient');
    expect(controller.filteredModules, isEmpty);
    controller.setSearchQuery('2.5');
    expect(controller.filteredModules.map((module) => module.idModule), [8]);
  });

  test(
    'updates module state after successful create, update, and delete',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (request.method == 'GET') {
            return switch (request.url.path) {
              '/modules' => http.Response(
                '[{"idModule":8,"nomModule":"Algorithms","coefficient":2,'
                '"idFiliere":7,"nomFiliere":"Data","idProfesseur":12,'
                '"nomProfesseur":"Ali"}]',
                200,
              ),
              '/filieres' => http.Response('[]', 200),
              '/professeurs' => http.Response('[]', 200),
              _ => fail('Unexpected endpoint: ${request.url.path}'),
            };
          }
          if (request.method == 'DELETE') return http.Response('', 204);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final id = request.method == 'POST' ? 9 : 8;
          return http.Response(
            jsonEncode({
              'idModule': id,
              'nomModule': body['nomModule'],
              'coefficient': body['coefficient'],
              'idFiliere': body['idFiliere'],
              'nomFiliere': 'Data',
              'idProfesseur': body['idProfesseur'],
              'nomProfesseur': 'Ali',
            }),
            request.method == 'POST' ? 201 : 200,
          );
        }),
      );
      addTearDown(apiClient.close);
      final controller = ModuleController(
        moduleRepository: ModuleRepository(apiClient: apiClient),
        filiereRepository: FiliereRepository(apiClient: apiClient),
        professeurRepository: ProfesseurRepository(apiClient: apiClient),
      );
      addTearDown(controller.dispose);
      await controller.load();

      await controller.createModule(
        const ModuleCreateRequest(
          nomModule: 'Databases',
          coefficient: 3,
          idFiliere: 7,
          idProfesseur: 12,
        ),
      );
      expect(controller.modules.map((module) => module.idModule), [8, 9]);

      await controller.updateModule(
        8,
        const ModuleUpdateRequest(
          nomModule: 'Advanced Algorithms',
          coefficient: 4,
          idFiliere: 7,
          idProfesseur: 12,
        ),
      );
      expect(controller.modules.first.nomModule, 'Advanced Algorithms');

      await controller.deleteModule(9);
      expect(controller.modules.map((module) => module.idModule), [8]);
    },
  );

  test(
    'exposes load error and retries to an empty state without fake data',
    () async {
      var moduleRequestCount = 0;
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (request.url.path == '/modules') {
            moduleRequestCount++;
            if (moduleRequestCount == 1) {
              return http.Response('{"message":"Server unavailable"}', 500);
            }
            return http.Response('[]', 200);
          }
          return http.Response('[]', 200);
        }),
      );
      addTearDown(apiClient.close);
      final controller = ModuleController(
        moduleRepository: ModuleRepository(apiClient: apiClient),
        filiereRepository: FiliereRepository(apiClient: apiClient),
        professeurRepository: ProfesseurRepository(apiClient: apiClient),
      );
      addTearDown(controller.dispose);

      await controller.load();
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, 'Server unavailable');
      expect(controller.modules, isEmpty);

      await controller.refresh();
      expect(controller.errorMessage, isNull);
      expect(controller.modules, isEmpty);
      expect(moduleRequestCount, 2);
    },
  );
}
