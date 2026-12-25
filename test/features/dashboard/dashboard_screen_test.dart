import 'dart:convert';

import 'package:estem_admin_app/app/theme/app_theme.dart';
import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/auth/data/auth_repository.dart';
import 'package:estem_admin_app/features/auth/presentation/auth_controller.dart';
import 'package:estem_admin_app/features/dashboard/data/dashboard_repository.dart';
import 'package:estem_admin_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:estem_admin_app/screens/dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../helpers/auth_test_helpers.dart';

void main() {
  testWidgets('renders the actual dashboard statistics and resource counts', (
    tester,
  ) async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        return switch (request.url.path) {
          '/students/stats' => http.Response(
            jsonEncode({
              'totalEtudiants': 123,
              'nombreAdmis': 97,
              'tauxReussitePourcent': 78.86,
              'moyenneGenerale': 12.45,
            }),
            200,
          ),
          '/filieres' => http.Response('[{},{}]', 200),
          '/professeurs' => http.Response('[{}]', 200),
          '/modules' => http.Response('[{},{},{}]', 200),
          _ => http.Response('[]', 200),
        };
      }),
    );
    addTearDown(apiClient.close);
    final authController = AuthController(
      repository: AuthRepository(
        apiClient: apiClient,
        tokenStore: MemoryTokenStore(),
      ),
    );
    addTearDown(authController.dispose);
    final dashboardController = DashboardController(
      repository: DashboardRepository(apiClient: apiClient),
    );
    addTearDown(dashboardController.dispose);
    await dashboardController.load();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(value: authController),
          ChangeNotifierProvider<DashboardController>.value(
            value: dashboardController,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const DashboardScreen(adminName: 'Administrateur ESTEM'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bienvenue, Administrateur ESTEM'), findsOneWidget);
    expect(find.text('123'), findsOneWidget);
    expect(find.text('97'), findsOneWidget);
    expect(find.text('78,86%'), findsOneWidget);
    expect(find.text('12,45'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Ressources de l’établissement'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });
}
