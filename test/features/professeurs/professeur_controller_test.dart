import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/professeurs/data/professeur_repository.dart';
import 'package:estem_admin_app/features/professeurs/models/professeur_requests.dart';
import 'package:estem_admin_app/features/professeurs/presentation/professeur_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('updates its list after successful create, update, and delete', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(
            '[{"idProfesseur":1,"username":"prof1","nom":"Ali","prenom":"Sara",'
            '"email":"sara@example.test","specialite":"Maths","role":"PROFESSEUR"}]',
            200,
          );
        }
        if (request.method == 'DELETE') return http.Response('', 204);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final id = request.method == 'POST' ? 2 : 1;
        return http.Response(
          jsonEncode({
            'idProfesseur': id,
            'username': request.method == 'POST' ? body['username'] : 'prof1',
            'nom': body['nom'],
            'prenom': body['prenom'],
            'email': body['email'],
            'specialite': body['specialite'],
            'role': 'PROFESSEUR',
          }),
          request.method == 'POST' ? 201 : 200,
        );
      }),
    );
    addTearDown(apiClient.close);
    final controller = ProfesseurController(
      repository: ProfesseurRepository(apiClient: apiClient),
    );
    addTearDown(controller.dispose);
    await controller.load();

    await controller.createProfesseur(
      const ProfesseurCreateRequest(
        username: 'prof2',
        password: 'TemporaryPass1',
        nom: 'Naji',
        prenom: 'Youssef',
        email: 'youssef@example.test',
        specialite: 'Physique',
      ),
    );
    expect(controller.professeurs.map((item) => item.idProfesseur), [1, 2]);

    await controller.updateProfesseur(
      1,
      const ProfesseurUpdateRequest(
        nom: 'Ali',
        prenom: 'Sara',
        email: 'sara@example.test',
        specialite: 'Physique',
      ),
    );
    expect(controller.professeurs.first.specialite, 'Physique');

    await controller.deleteProfesseur(2);
    expect(controller.professeurs.map((item) => item.idProfesseur), [1]);
  });

  test(
    'searches professors locally by name, username, email, and specialty',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          return http.Response(
            jsonEncode([
              {
                'idProfesseur': 1,
                'username': 'prof.sara',
                'nom': 'Ali',
                'prenom': 'Sara',
                'email': 'sara@example.test',
                'specialite': 'Mathematiques',
                'role': 'PROFESSEUR',
              },
              {
                'idProfesseur': 2,
                'username': 'prof.youssef',
                'nom': 'Naji',
                'prenom': 'Youssef',
                'email': 'youssef@example.test',
                'specialite': 'Physique',
                'role': 'PROFESSEUR',
              },
            ]),
            200,
          );
        }),
      );
      addTearDown(apiClient.close);
      final controller = ProfesseurController(
        repository: ProfesseurRepository(apiClient: apiClient),
      );
      addTearDown(controller.dispose);
      await controller.load();

      controller.setSearchQuery('MATHEMATIQUES');
      expect(controller.filteredProfesseurs.map((item) => item.idProfesseur), [
        1,
      ]);

      controller.setSearchQuery('prof.youssef');
      expect(controller.filteredProfesseurs.map((item) => item.idProfesseur), [
        2,
      ]);
    },
  );
}
