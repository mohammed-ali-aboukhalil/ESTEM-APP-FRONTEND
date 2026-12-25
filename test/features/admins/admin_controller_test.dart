import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/admins/data/admin_repository.dart';
import 'package:estem_admin_app/features/admins/models/admin_requests.dart';
import 'package:estem_admin_app/features/admins/presentation/admin_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _admin = {
  'idAdmin': 4,
  'username': 'admin4',
  'nom': 'Ali',
  'prenom': 'Sara',
  'email': 'sara@example.test',
  'role': 'ADMIN',
};

void main() {
  test(
    'loads administrator list and searches by name, username and role',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          expect(request.url.path, '/admins');
          return http.Response(jsonEncode([_admin]), 200);
        }),
      );
      addTearDown(apiClient.close);
      final controller = AdminController(
        repository: AdminRepository(apiClient: apiClient),
      );
      addTearDown(controller.dispose);
      await controller.load();

      expect(controller.admins.single.fullName, 'Sara Ali');
      controller.setSearchQuery('sara');
      expect(controller.filteredAdmins.map((admin) => admin.idAdmin), [4]);
      controller.setSearchQuery('admin4');
      expect(controller.filteredAdmins.map((admin) => admin.idAdmin), [4]);
      controller.setSearchQuery('admin');
      expect(controller.filteredAdmins.map((admin) => admin.idAdmin), [4]);
      controller.setSearchQuery('not found');
      expect(controller.filteredAdmins, isEmpty);
    },
  );

  test('updates controller state after create, update and delete', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(jsonEncode([_admin]), 200);
        }
        if (request.method == 'DELETE') return http.Response('', 204);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final idAdmin = request.method == 'POST' ? 5 : 4;
        return http.Response(
          jsonEncode({
            'idAdmin': idAdmin,
            'username': body['username'] ?? 'admin4',
            'nom': body['nom'],
            'prenom': body['prenom'],
            'email': body['email'],
            'role': 'ADMIN',
          }),
          request.method == 'POST' ? 201 : 200,
        );
      }),
    );
    addTearDown(apiClient.close);
    final controller = AdminController(
      repository: AdminRepository(apiClient: apiClient),
    );
    addTearDown(controller.dispose);
    await controller.load();

    await controller.createAdmin(
      const AdminCreateRequest(
        username: 'admin5',
        password: 'TemporaryPass1',
        nom: 'Hassan',
        prenom: 'Nour',
        email: 'nour@example.test',
      ),
    );
    expect(controller.admins.map((admin) => admin.idAdmin), [4, 5]);

    await controller.updateAdmin(
      4,
      const AdminUpdateRequest(
        nom: 'Ali updated',
        prenom: 'Sara',
        email: 'updated@example.test',
      ),
    );
    expect(controller.admins.first.email, 'updated@example.test');

    await controller.deleteAdmin(5);
    expect(controller.admins.map((admin) => admin.idAdmin), [4]);
  });

  test(
    'exposes an authorization error and can retry to an empty response',
    () async {
      var requests = 0;
      final apiClient = ApiClient(
        httpClient: MockClient((_) async {
          requests++;
          if (requests == 1) {
            return http.Response.bytes(
              utf8.encode(jsonEncode({'message': 'Accès refusé.'})),
              403,
            );
          }
          return http.Response('[]', 200);
        }),
      );
      addTearDown(apiClient.close);
      final controller = AdminController(
        repository: AdminRepository(apiClient: apiClient),
      );
      addTearDown(controller.dispose);

      await controller.load();
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, 'Accès refusé.');
      expect(controller.admins, isEmpty);

      await controller.refresh();
      expect(controller.errorMessage, isNull);
      expect(controller.admins, isEmpty);
    },
  );
}
