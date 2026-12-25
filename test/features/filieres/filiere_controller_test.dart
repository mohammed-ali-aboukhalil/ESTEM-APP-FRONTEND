import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/filieres/data/filiere_repository.dart';
import 'package:estem_admin_app/features/filieres/models/filiere_request.dart';
import 'package:estem_admin_app/features/filieres/presentation/filiere_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'updates local list only after successful create, update, and delete',
    () async {
      var nextId = 8;
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (request.method == 'GET') {
            return http.Response(
              '[{"idFiliere":7,"codeFiliere":"SDDI","nomFiliere":"Data"}]',
              200,
            );
          }
          if (request.method == 'DELETE') return http.Response('', 204);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final id = request.method == 'POST' ? nextId++ : 7;
          return http.Response(
            jsonEncode({
              'idFiliere': id,
              'codeFiliere': body['codeFiliere'],
              'nomFiliere': body['nomFiliere'],
            }),
            request.method == 'POST' ? 201 : 200,
          );
        }),
      );
      addTearDown(apiClient.close);
      final controller = FiliereController(
        repository: FiliereRepository(apiClient: apiClient),
      );
      addTearDown(controller.dispose);
      await controller.load();

      await controller.createFiliere(
        const FiliereRequest(codeFiliere: 'GE', nomFiliere: 'Electrique'),
      );
      expect(controller.filieres.map((item) => item.idFiliere), [7, 8]);

      await controller.updateFiliere(
        7,
        const FiliereRequest(codeFiliere: 'SDDI', nomFiliere: 'Data Science'),
      );
      expect(controller.filieres.first.nomFiliere, 'Data Science');

      await controller.deleteFiliere(8);
      expect(controller.filieres.map((item) => item.idFiliere), [7]);
    },
  );
}
