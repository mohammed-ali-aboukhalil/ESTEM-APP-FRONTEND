import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';
import 'package:estem_admin_app/features/admins/data/admin_repository.dart';
import 'package:estem_admin_app/features/admins/models/admin_requests.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const adminJson = {
    'idAdmin': 4,
    'username': 'admin4',
    'nom': 'Ali',
    'prenom': 'Sara',
    'email': 'sara@example.test',
    'role': 'ADMIN',
  };

  test('loads exact AdminResponse fields from GET /admins', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/admins');
        return http.Response(jsonEncode([adminJson]), 200);
      }),
    );
    addTearDown(apiClient.close);
    final repository = AdminRepository(apiClient: apiClient);

    final admins = await repository.getAdmins();

    expect(admins, hasLength(1));
    expect(admins.single.idAdmin, 4);
    expect(admins.single.username, 'admin4');
    expect(admins.single.nom, 'Ali');
    expect(admins.single.prenom, 'Sara');
    expect(admins.single.email, 'sara@example.test');
    expect(admins.single.role, 'ADMIN');
  });

  test('accepts a real empty admin list', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async => http.Response('[]', 200)),
    );
    addTearDown(apiClient.close);
    final repository = AdminRepository(apiClient: apiClient);

    expect(await repository.getAdmins(), isEmpty);
  });

  test('sends only AdminCreateRequest fields in POST /admins', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/admins');
        expect(jsonDecode(request.body), {
          'username': 'admin5',
          'password': 'TemporaryPass1',
          'nom': 'Hassan',
          'prenom': 'Nour',
          'email': 'nour@example.test',
        });
        return http.Response(jsonEncode(adminJson), 201);
      }),
    );
    addTearDown(apiClient.close);
    final repository = AdminRepository(apiClient: apiClient);

    final admin = await repository.createAdmin(
      const AdminCreateRequest(
        username: 'admin5',
        password: 'TemporaryPass1',
        nom: 'Hassan',
        prenom: 'Nour',
        email: 'nour@example.test',
      ),
    );

    expect(admin.idAdmin, 4);
  });

  test('sends only AdminUpdateRequest fields in PUT /admins/{id}', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/admins/4');
        expect(jsonDecode(request.body), {
          'nom': 'Ali updated',
          'prenom': 'Sara updated',
          'email': 'updated@example.test',
        });
        return http.Response(
          '{"idAdmin":4,"username":"admin4","nom":"Ali updated",'
          '"prenom":"Sara updated","email":"updated@example.test",'
          '"role":"ADMIN"}',
          200,
        );
      }),
    );
    addTearDown(apiClient.close);
    final repository = AdminRepository(apiClient: apiClient);

    final admin = await repository.updateAdmin(
      4,
      const AdminUpdateRequest(
        nom: 'Ali updated',
        prenom: 'Sara updated',
        email: 'updated@example.test',
      ),
    );

    expect(admin.username, 'admin4');
    expect(admin.email, 'updated@example.test');
  });

  test('deletes an admin and preserves HTTP 404 and 409 responses', () async {
    var statusCode = 204;
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        if (statusCode == 204) return http.Response('', 204);
        final message = statusCode == 409
            ? 'Impossible de supprimer le dernier administrateur du système.'
            : 'Administrateur introuvable.';
        return http.Response.bytes(
          utf8.encode(jsonEncode({'message': message})),
          statusCode,
        );
      }),
    );
    addTearDown(apiClient.close);
    final repository = AdminRepository(apiClient: apiClient);

    await repository.deleteAdmin(4);
    statusCode = 409;
    await expectLater(
      repository.deleteAdmin(4),
      throwsA(
        isA<ApiConflictException>().having(
          (error) => error.message,
          'message',
          'Impossible de supprimer le dernier administrateur du système.',
        ),
      ),
    );
    statusCode = 404;
    await expectLater(
      repository.deleteAdmin(4),
      throwsA(isA<ApiNotFoundException>()),
    );
  });

  test(
    'surfaces duplicate conflicts, validation errors and forbidden access',
    () async {
      var statusCode = 409;
      final apiClient = ApiClient(
        httpClient: MockClient((_) async {
          if (statusCode == 400) {
            return http.Response(
              '{"message":"Invalid fields.","validationErrors":{"email":"invalid"}}',
              400,
            );
          }
          final message = statusCode == 409
              ? 'Duplicate username.'
              : 'Access denied.';
          return http.Response.bytes(
            utf8.encode(jsonEncode({'message': message})),
            statusCode,
          );
        }),
      );
      addTearDown(apiClient.close);
      final repository = AdminRepository(apiClient: apiClient);

      await expectLater(
        repository.createAdmin(
          const AdminCreateRequest(
            username: 'admin5',
            password: 'TemporaryPass1',
            nom: 'Hassan',
            prenom: 'Nour',
            email: 'nour@example.test',
          ),
        ),
        throwsA(isA<ApiConflictException>()),
      );
      statusCode = 400;
      await expectLater(
        repository.createAdmin(
          const AdminCreateRequest(
            username: 'admin5',
            password: 'TemporaryPass1',
            nom: 'Hassan',
            prenom: 'Nour',
            email: 'nour@example.test',
          ),
        ),
        throwsA(isA<ApiBadRequestException>()),
      );
      statusCode = 403;
      await expectLater(
        repository.getAdmins(),
        throwsA(isA<ApiForbiddenException>()),
      );
    },
  );

  test(
    'surfaces network errors instead of showing an empty admin list',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((_) {
          throw http.ClientException('offline');
        }),
      );
      addTearDown(apiClient.close);
      final repository = AdminRepository(apiClient: apiClient);

      await expectLater(
        repository.getAdmins(),
        throwsA(isA<ApiNetworkException>()),
      );
    },
  );
}
