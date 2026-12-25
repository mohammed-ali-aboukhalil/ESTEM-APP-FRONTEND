import 'dart:async';
import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/admins/data/admin_repository.dart';
import 'package:estem_admin_app/features/admins/presentation/admin_controller.dart';
import 'package:estem_admin_app/screens/admins_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

const _adminResponse =
    '[{"idAdmin":4,"username":"admin4","nom":"Ali","prenom":"Sara",'
    '"email":"sara@example.test","role":"ADMIN"}]';

void main() {
  testWidgets('shows administrator response fields and filters locally', (
    tester,
  ) async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.url.path, '/admins');
        return http.Response(_adminResponse, 200);
      }),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    expect(find.text('Sara Ali'), findsOneWidget);
    expect(find.text('ID 4 • admin4'), findsOneWidget);
    expect(find.text('sara@example.test'), findsOneWidget);
    expect(find.text('Rôle : ADMIN'), findsOneWidget);
    expect(find.textContaining('password'), findsNothing);

    await tester.enterText(find.byType(TextField), 'unknown');
    await tester.pumpAndSettle();
    expect(
      find.text('Aucun administrateur ne correspond à la recherche.'),
      findsOneWidget,
    );
  });

  testWidgets('shows loading while the administrator request is pending', (
    tester,
  ) async {
    final pendingResponse = Completer<http.Response>();
    final apiClient = ApiClient(
      httpClient: MockClient((_) => pendingResponse.future),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    pendingResponse.complete(http.Response('[]', 200));
    await tester.pumpAndSettle();
    expect(find.text('Aucun administrateur disponible.'), findsOneWidget);
  });

  testWidgets('shows HTTP 403 and retries to an empty state', (tester) async {
    var requestCount = 0;
    final apiClient = ApiClient(
      httpClient: MockClient((_) async {
        requestCount++;
        if (requestCount == 1) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({'message': 'Accès réservé aux administrateurs.'}),
            ),
            403,
          );
        }
        return http.Response('[]', 200);
      }),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    expect(find.text('Accès réservé aux administrateurs.'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(requestCount, 2);
    expect(find.text('Aucun administrateur disponible.'), findsOneWidget);
  });

  testWidgets('create form masks password and validates required fields', (
    tester,
  ) async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async => http.Response(_adminResponse, 200)),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    final passwordTextField = tester.widget<TextField>(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.obscureText,
      ),
    );
    expect(passwordTextField.obscureText, isTrue);
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Le nom d’utilisateur est obligatoire.'), findsOneWidget);
    expect(find.text('Le mot de passe est obligatoire.'), findsOneWidget);
    expect(find.text('Le nom est obligatoire.'), findsOneWidget);
    expect(find.text('Le prénom est obligatoire.'), findsOneWidget);
    expect(find.text('L’adresse email est obligatoire.'), findsOneWidget);
  });

  testWidgets('edit form omits username and password request fields', (
    tester,
  ) async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async => http.Response(_adminResponse, 200)),
    );
    addTearDown(apiClient.close);
    final controller = _controller(apiClient);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Actions administrateur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();

    expect(find.text('Modifier l’administrateur'), findsOneWidget);
    expect(find.text('Nom d’utilisateur'), findsOneWidget);
    expect(find.text('Mot de passe'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.obscureText,
      ),
      findsNothing,
    );
  });
}

AdminController _controller(ApiClient apiClient) {
  return AdminController(repository: AdminRepository(apiClient: apiClient));
}

Widget _app(AdminController controller) {
  return ChangeNotifierProvider.value(
    value: controller,
    child: const MaterialApp(home: AdminsScreen()),
  );
}
