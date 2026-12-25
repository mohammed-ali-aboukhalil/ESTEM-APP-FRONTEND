// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'package:estem_admin_app/app/routes.dart';
import 'package:estem_admin_app/app/widgets/authenticated_shell.dart';
import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/auth/data/auth_repository.dart';
import 'package:estem_admin_app/features/auth/presentation/auth_controller.dart';
import 'package:estem_admin_app/main.dart';

import 'helpers/auth_test_helpers.dart';

void main() {
  testWidgets('App initialization test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    final tokenStore = MemoryTokenStore();
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        fail('Aucun appel API ne doit être effectué sans session.');
      }),
    );
    addTearDown(apiClient.close);
    final controller = AuthController(
      repository: AuthRepository(apiClient: apiClient, tokenStore: tokenStore),
    );
    await controller.initialize();
    await tester.pumpWidget(EstemAdminApp(authController: controller));
    await tester.pumpAndSettle();

    // Verify that the login screen is displayed.
    expect(find.text("Espace Administration"), findsOneWidget);
    expect(find.text("SE CONNECTER"), findsOneWidget);
  });

  testWidgets('Authenticated shell exposes mobile navigation and more menu', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AuthenticatedShell(
          location: AppRoutes.dashboard,
          child: const Scaffold(body: Text('Dashboard')),
        ),
      ),
    );

    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Étudiants'), findsOneWidget);
    expect(find.text('Plus'), findsOneWidget);

    await tester.tap(find.text('Plus'));
    await tester.pumpAndSettle();

    expect(find.text('Filières et classements'), findsOneWidget);
    expect(find.text('Professeurs'), findsOneWidget);
    expect(find.text('Modules'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Administrateurs'), findsOneWidget);
  });
}
