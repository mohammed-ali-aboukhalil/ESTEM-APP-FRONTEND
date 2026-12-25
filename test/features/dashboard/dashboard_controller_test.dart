import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/dashboard/data/dashboard_repository.dart';
import 'package:estem_admin_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'retries after a server error and loads statistics successfully',
    () async {
      var statsRequests = 0;
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (request.url.path == '/students/stats') {
            statsRequests++;
            if (statsRequests == 1) {
              return http.Response('{"message":"Erreur temporaire"}', 500);
            }
            return http.Response(
              jsonEncode({
                'totalEtudiants': 10,
                'nombreAdmis': 8,
                'tauxReussitePourcent': 80,
                'moyenneGenerale': 13.25,
              }),
              200,
            );
          }
          return http.Response('[]', 200);
        }),
      );
      addTearDown(apiClient.close);
      final controller = DashboardController(
        repository: DashboardRepository(apiClient: apiClient),
      );
      addTearDown(controller.dispose);

      await controller.load();
      expect(controller.isLoading, isFalse);
      expect(controller.data, isNull);
      expect(controller.errorMessage, 'Erreur temporaire');

      await controller.refresh();

      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
      expect(controller.data?.stats?.totalEtudiants, 10);
      expect(statsRequests, 2);
    },
  );

  test('prevents duplicate requests while a load is in progress', () async {
    var requestCount = 0;
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/students/stats') requestCount++;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        if (request.url.path == '/students/stats') {
          return http.Response(
            '{"totalEtudiants":0,"nombreAdmis":0,"tauxReussitePourcent":0,"moyenneGenerale":0}',
            200,
          );
        }
        return http.Response('[]', 200);
      }),
    );
    addTearDown(apiClient.close);
    final controller = DashboardController(
      repository: DashboardRepository(apiClient: apiClient),
    );
    addTearDown(controller.dispose);

    await Future.wait([controller.load(), controller.load()]);

    expect(requestCount, 1);
  });
}
