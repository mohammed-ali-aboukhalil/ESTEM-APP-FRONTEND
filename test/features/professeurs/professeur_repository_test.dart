import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';
import 'package:estem_admin_app/features/professeurs/data/professeur_repository.dart';
import 'package:estem_admin_app/features/professeurs/models/professeur_requests.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const professeurJson = {
    'idProfesseur': 12,
    'username': 'prof12',
    'nom': 'Ali',
    'prenom': 'Sara',
    'email': 'sara@example.test',
    'specialite': 'Mathematiques',
    'role': 'PROFESSEUR',
  };

  test('loads professors using GET /professeurs', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/professeurs');
        return http.Response(jsonEncode([professeurJson]), 200);
      }),
    );
    addTearDown(apiClient.close);
    final repository = ProfesseurRepository(apiClient: apiClient);

    final professeurs = await repository.getProfesseurs();

    expect(professeurs, hasLength(1));
    expect(professeurs.single.idProfesseur, 12);
    expect(professeurs.single.username, 'prof12');
    expect(professeurs.single.fullName, 'Sara Ali');
    expect(professeurs.single.email, 'sara@example.test');
    expect(professeurs.single.specialite, 'Mathematiques');
    expect(professeurs.single.role, 'PROFESSEUR');
  });

  test('accepts an empty professor list', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async => http.Response('[]', 200)),
    );
    addTearDown(apiClient.close);
    final repository = ProfesseurRepository(apiClient: apiClient);

    expect(await repository.getProfesseurs(), isEmpty);
  });

  test(
    'sends exact create DTO fields including password only on creation',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/professeurs');
          expect(jsonDecode(request.body), {
            'username': 'prof13',
            'password': 'TemporaryPass1',
            'nom': 'Hassan',
            'prenom': 'Nour',
            'email': 'nour@example.test',
            'specialite': 'Physique',
          });
          return http.Response(jsonEncode(professeurJson), 201);
        }),
      );
      addTearDown(apiClient.close);
      final repository = ProfesseurRepository(apiClient: apiClient);

      final professeur = await repository.createProfesseur(
        const ProfesseurCreateRequest(
          username: 'prof13',
          password: 'TemporaryPass1',
          nom: 'Hassan',
          prenom: 'Nour',
          email: 'nour@example.test',
          specialite: 'Physique',
        ),
      );

      expect(professeur.idProfesseur, 12);
    },
  );

  test('sends exact update DTO fields without username or password', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/professeurs/12');
        expect(jsonDecode(request.body), {
          'nom': 'Ali',
          'prenom': 'Sara',
          'email': 'sara@example.test',
          'specialite': 'Mathematiques',
        });
        return http.Response(jsonEncode(professeurJson), 200);
      }),
    );
    addTearDown(apiClient.close);
    final repository = ProfesseurRepository(apiClient: apiClient);

    final professeur = await repository.updateProfesseur(
      12,
      const ProfesseurUpdateRequest(
        nom: 'Ali',
        prenom: 'Sara',
        email: 'sara@example.test',
        specialite: 'Mathematiques',
      ),
    );

    expect(professeur.username, 'prof12');
  });

  test('deletes professors and preserves HTTP 404 and 409 errors', () async {
    var statusCode = 204;
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.path, '/professeurs/12');
        if (statusCode == 204) return http.Response('', 204);
        final message = statusCode == 409
            ? 'Professor is assigned to modules.'
            : 'Professor not found.';
        return http.Response(jsonEncode({'message': message}), statusCode);
      }),
    );
    addTearDown(apiClient.close);
    final repository = ProfesseurRepository(apiClient: apiClient);

    await repository.deleteProfesseur(12);
    statusCode = 409;
    await expectLater(
      repository.deleteProfesseur(12),
      throwsA(
        isA<ApiConflictException>().having(
          (error) => error.message,
          'message',
          'Professor is assigned to modules.',
        ),
      ),
    );
    statusCode = 404;
    await expectLater(
      repository.deleteProfesseur(12),
      throwsA(isA<ApiNotFoundException>()),
    );
  });

  test('surfaces HTTP 400 validation details from create', () async {
    final apiClient = ApiClient(
      httpClient: MockClient(
        (_) async => http.Response(
          '{"message":"Invalid data.","validationErrors":{"email":"Invalid email"}}',
          400,
        ),
      ),
    );
    addTearDown(apiClient.close);
    final repository = ProfesseurRepository(apiClient: apiClient);

    await expectLater(
      repository.createProfesseur(
        const ProfesseurCreateRequest(
          username: 'prof13',
          password: 'TemporaryPass1',
          nom: 'Hassan',
          prenom: 'Nour',
          email: 'nour@example.test',
          specialite: 'Physique',
        ),
      ),
      throwsA(
        isA<ApiBadRequestException>().having(
          (error) => error.message,
          'message',
          contains('email'),
        ),
      ),
    );
  });

  test('surfaces network errors without returning an empty list', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        throw http.ClientException('offline');
      }),
    );
    addTearDown(apiClient.close);
    final repository = ProfesseurRepository(apiClient: apiClient);

    await expectLater(
      repository.getProfesseurs(),
      throwsA(isA<ApiNetworkException>()),
    );
  });
}
