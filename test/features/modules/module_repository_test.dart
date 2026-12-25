import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';
import 'package:estem_admin_app/features/modules/data/module_repository.dart';
import 'package:estem_admin_app/features/modules/models/module_requests.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const moduleJson = {
    'idModule': 8,
    'nomModule': 'Algorithmique',
    'coefficient': 2.5,
    'idFiliere': 7,
    'nomFiliere': 'Data Science',
    'idProfesseur': 12,
    'nomProfesseur': 'Ali',
  };

  test('loads the exact ModuleResponse fields from GET /modules', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/modules');
        return http.Response(jsonEncode([moduleJson]), 200);
      }),
    );
    addTearDown(apiClient.close);
    final repository = ModuleRepository(apiClient: apiClient);

    final modules = await repository.getModules();

    expect(modules, hasLength(1));
    expect(modules.single.idModule, 8);
    expect(modules.single.nomModule, 'Algorithmique');
    expect(modules.single.coefficient, 2.5);
    expect(modules.single.idFiliere, 7);
    expect(modules.single.nomFiliere, 'Data Science');
    expect(modules.single.idProfesseur, 12);
    expect(modules.single.nomProfesseur, 'Ali');
  });

  test('accepts an empty module list response', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async => http.Response('[]', 200)),
    );
    addTearDown(apiClient.close);
    final repository = ModuleRepository(apiClient: apiClient);

    expect(await repository.getModules(), isEmpty);
  });

  test('sends scalar relation IDs in the exact create request', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/modules');
        expect(jsonDecode(request.body), {
          'nomModule': 'Algorithmique',
          'coefficient': 2.5,
          'idFiliere': 7,
          'idProfesseur': 12,
        });
        return http.Response(jsonEncode(moduleJson), 201);
      }),
    );
    addTearDown(apiClient.close);
    final repository = ModuleRepository(apiClient: apiClient);

    final module = await repository.createModule(
      const ModuleCreateRequest(
        nomModule: 'Algorithmique',
        coefficient: 2.5,
        idFiliere: 7,
        idProfesseur: 12,
      ),
    );

    expect(module.idModule, 8);
  });

  test('sends required scalar IDs in the exact update request', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/modules/8');
        expect(jsonDecode(request.body), {
          'nomModule': 'Algorithmique avancee',
          'coefficient': 3,
          'idFiliere': 7,
          'idProfesseur': 12,
        });
        return http.Response(
          '{"idModule":8,"nomModule":"Algorithmique avancee","coefficient":3,'
          '"idFiliere":7,"nomFiliere":"Data Science","idProfesseur":12,'
          '"nomProfesseur":"Ali"}',
          200,
        );
      }),
    );
    addTearDown(apiClient.close);
    final repository = ModuleRepository(apiClient: apiClient);

    final module = await repository.updateModule(
      8,
      const ModuleUpdateRequest(
        nomModule: 'Algorithmique avancee',
        coefficient: 3,
        idFiliere: 7,
        idProfesseur: 12,
      ),
    );

    expect(module.coefficient, 3);
    expect(module.idFiliere, 7);
    expect(module.idProfesseur, 12);
  });

  test('deletes modules and preserves HTTP 404 and 409 errors', () async {
    var statusCode = 204;
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        if (statusCode == 204) return http.Response('', 204);
        final message = statusCode == 409
            ? 'Module has grades attached.'
            : 'Module not found.';
        return http.Response(jsonEncode({'message': message}), statusCode);
      }),
    );
    addTearDown(apiClient.close);
    final repository = ModuleRepository(apiClient: apiClient);

    await repository.deleteModule(8);
    statusCode = 409;
    await expectLater(
      repository.deleteModule(8),
      throwsA(
        isA<ApiConflictException>().having(
          (error) => error.message,
          'message',
          'Module has grades attached.',
        ),
      ),
    );
    statusCode = 404;
    await expectLater(
      repository.deleteModule(8),
      throwsA(isA<ApiNotFoundException>()),
    );
  });

  test('preserves backend validation errors from module creation', () async {
    final apiClient = ApiClient(
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'message': 'Invalid coefficient.',
            'validationErrors': {'coefficient': 'must be positive'},
          }),
          400,
        ),
      ),
    );
    addTearDown(apiClient.close);
    final repository = ModuleRepository(apiClient: apiClient);

    await expectLater(
      repository.createModule(
        const ModuleCreateRequest(
          nomModule: 'Algorithmique',
          coefficient: 0,
          idFiliere: 7,
          idProfesseur: 12,
        ),
      ),
      throwsA(
        isA<ApiBadRequestException>().having(
          (error) => error.message,
          'message',
          'Invalid coefficient.\ncoefficient: must be positive',
        ),
      ),
    );
  });

  test('surfaces network errors and never substitutes an empty list', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        throw http.ClientException('offline');
      }),
    );
    addTearDown(apiClient.close);
    final repository = ModuleRepository(apiClient: apiClient);

    await expectLater(
      repository.getModules(),
      throwsA(isA<ApiNetworkException>()),
    );
  });
}
