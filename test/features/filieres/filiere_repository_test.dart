import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';
import 'package:estem_admin_app/features/filieres/data/filiere_repository.dart';
import 'package:estem_admin_app/features/filieres/models/filiere_request.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const filiereJson = {
    'idFiliere': 7,
    'codeFiliere': 'SDDI',
    'nomFiliere': 'Science des Donnees',
  };

  test('loads FiliereResponse data from GET /filieres', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/filieres');
        return http.Response(jsonEncode([filiereJson]), 200);
      }),
    );
    addTearDown(apiClient.close);
    final repository = FiliereRepository(apiClient: apiClient);

    final filieres = await repository.getFilieres();

    expect(filieres, hasLength(1));
    expect(filieres.single.idFiliere, 7);
    expect(filieres.single.codeFiliere, 'SDDI');
    expect(filieres.single.nomFiliere, 'Science des Donnees');
  });

  test('accepts a real empty list response', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async => http.Response('[]', 200)),
    );
    addTearDown(apiClient.close);
    final repository = FiliereRepository(apiClient: apiClient);

    expect(await repository.getFilieres(), isEmpty);
    expect(await repository.getClassement(7), isEmpty);
  });

  test('sends only codeFiliere and nomFiliere when creating', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/filieres');
        expect(jsonDecode(request.body), {
          'codeFiliere': 'sddi',
          'nomFiliere': 'Science des Données',
        });
        return http.Response(jsonEncode(filiereJson), 201);
      }),
    );
    addTearDown(apiClient.close);
    final repository = FiliereRepository(apiClient: apiClient);

    final filiere = await repository.createFiliere(
      const FiliereRequest(
        codeFiliere: 'sddi',
        nomFiliere: 'Science des Données',
      ),
    );

    expect(filiere.codeFiliere, 'SDDI');
  });

  test('sends only codeFiliere and nomFiliere when updating', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/filieres/7');
        expect(jsonDecode(request.body), {
          'codeFiliere': 'GI',
          'nomFiliere': 'Genie Informatique',
        });
        return http.Response(
          '{"idFiliere":7,"codeFiliere":"GI","nomFiliere":"Genie Informatique"}',
          200,
        );
      }),
    );
    addTearDown(apiClient.close);
    final repository = FiliereRepository(apiClient: apiClient);

    final filiere = await repository.updateFiliere(
      7,
      const FiliereRequest(codeFiliere: 'GI', nomFiliere: 'Genie Informatique'),
    );

    expect(filiere.idFiliere, 7);
    expect(filiere.codeFiliere, 'GI');
  });

  test('reads the exact ranking DTO from GET /filieres/{id}/classement', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/filieres/7/classement');
        return http.Response(
          '[{"idStudent":18,"nomComplet":"Sara Ali","moyenne":15.75,"rang":1}]',
          200,
        );
      }),
    );
    addTearDown(apiClient.close);
    final repository = FiliereRepository(apiClient: apiClient);

    final ranking = await repository.getClassement(7);

    expect(ranking, hasLength(1));
    expect(ranking.single.idStudent, 18);
    expect(ranking.single.nomComplet, 'Sara Ali');
    expect(ranking.single.moyenne, 15.75);
    expect(ranking.single.rang, 1);
  });

  test('deletes a filiere and preserves HTTP 404 and 409 errors', () async {
    var statusCode = 204;
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        if (statusCode == 204) return http.Response('', 204);
        final message = statusCode == 409
            ? 'Filiere has students or modules.'
            : 'Filiere not found.';
        return http.Response(jsonEncode({'message': message}), statusCode);
      }),
    );
    addTearDown(apiClient.close);
    final repository = FiliereRepository(apiClient: apiClient);

    await repository.deleteFiliere(7);
    statusCode = 409;
    await expectLater(
      repository.deleteFiliere(7),
      throwsA(isA<ApiConflictException>()),
    );
    statusCode = 404;
    await expectLater(
      repository.deleteFiliere(7),
      throwsA(isA<ApiNotFoundException>()),
    );
  });

  test('surfaces network errors without returning fabricated lists', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        throw http.ClientException('offline');
      }),
    );
    addTearDown(apiClient.close);
    final repository = FiliereRepository(apiClient: apiClient);

    await expectLater(
      repository.getFilieres(),
      throwsA(isA<ApiNetworkException>()),
    );
  });
}
