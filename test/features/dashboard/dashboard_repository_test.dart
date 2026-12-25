import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';
import 'package:estem_admin_app/features/dashboard/data/dashboard_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const statsBody = {
    'totalEtudiants': 123,
    'nombreAdmis': 97,
    'tauxReussitePourcent': 78.86,
    'moyenneGenerale': 12.45,
  };

  test(
    'loads backend statistics and counts from the existing list endpoints',
    () async {
      final apiClient = ApiClient(
        baseUri: Uri.parse('https://api.example.test'),
        httpClient: MockClient((request) async {
          return switch (request.url.path) {
            '/students/stats' => http.Response(jsonEncode(statsBody), 200),
            '/filieres' => http.Response('[{},{}]', 200),
            '/professeurs' => http.Response('[{}]', 200),
            '/modules' => http.Response('[{},{},{}]', 200),
            _ => fail('Unexpected endpoint: ${request.url.path}'),
          };
        }),
      );
      addTearDown(apiClient.close);
      final repository = DashboardRepository(apiClient: apiClient);

      final data = await repository.fetchDashboard();

      expect(data.stats?.totalEtudiants, 123);
      expect(data.stats?.nombreAdmis, 97);
      expect(data.stats?.tauxReussitePourcent, 78.86);
      expect(data.stats?.moyenneGenerale, 12.45);
      expect(data.filieresCount, 2);
      expect(data.professeursCount, 1);
      expect(data.modulesCount, 3);
      expect(data.supplementaryErrors, isEmpty);
    },
  );

  test('treats an empty statistics response as unavailable data', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/students/stats') {
          return http.Response('', 204);
        }
        return http.Response('[]', 200);
      }),
    );
    addTearDown(apiClient.close);
    final repository = DashboardRepository(apiClient: apiClient);

    final data = await repository.fetchDashboard();

    expect(data.stats, isNull);
    expect(data.filieresCount, 0);
    expect(data.professeursCount, 0);
    expect(data.modulesCount, 0);
  });

  test(
    'shows available statistics when optional resource counts fail',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (request.url.path == '/students/stats') {
            return http.Response(jsonEncode(statsBody), 200);
          }
          return http.Response('{"message":"Service indisponible"}', 500);
        }),
      );
      addTearDown(apiClient.close);
      final repository = DashboardRepository(apiClient: apiClient);

      final data = await repository.fetchDashboard();

      expect(data.stats?.totalEtudiants, 123);
      expect(data.filieresCount, isNull);
      expect(data.professeursCount, isNull);
      expect(data.modulesCount, isNull);
      expect(data.supplementaryErrors, hasLength(3));
      expect(data.supplementaryErrors.first, 'Filières : Service indisponible');
    },
  );

  test(
    'surfaces a server error from the required statistics endpoint',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          if (request.url.path == '/students/stats') {
            return http.Response('{"message":"Erreur serveur"}', 500);
          }
          return http.Response('[]', 200);
        }),
      );
      addTearDown(apiClient.close);
      final repository = DashboardRepository(apiClient: apiClient);

      await expectLater(
        repository.fetchDashboard(),
        throwsA(
          isA<ApiServerException>().having(
            (error) => error.message,
            'message',
            'Erreur serveur',
          ),
        ),
      );
    },
  );

  test('surfaces a network failure from the statistics request', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        throw http.ClientException('offline');
      }),
    );
    addTearDown(apiClient.close);
    final repository = DashboardRepository(apiClient: apiClient);

    await expectLater(
      repository.fetchDashboard(),
      throwsA(isA<ApiNetworkException>()),
    );
  });

  test('rejects statistics fields that do not match the backend DTO', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/students/stats') {
          return http.Response('{"totalEtudiants":"123"}', 200);
        }
        return http.Response('[]', 200);
      }),
    );
    addTearDown(apiClient.close);
    final repository = DashboardRepository(apiClient: apiClient);

    await expectLater(
      repository.fetchDashboard(),
      throwsA(isA<ApiFormatException>()),
    );
  });
}
