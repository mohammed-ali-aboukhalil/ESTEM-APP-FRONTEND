import 'package:estem_admin_app/app/theme/app_theme.dart';
import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/filieres/data/filiere_repository.dart';
import 'package:estem_admin_app/features/filieres/presentation/filiere_controller.dart';
import 'package:estem_admin_app/features/filieres/presentation/filiere_form_sheet.dart';
import 'package:estem_admin_app/screens/filieres_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows filiere data and actual ranking values', (tester) async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        return switch (request.url.path) {
          '/filieres' => http.Response(
            '[{"idFiliere":7,"codeFiliere":"SDDI","nomFiliere":"Science"}]',
            200,
          ),
          '/filieres/7/classement' => http.Response(
            '[{"idStudent":18,"nomComplet":"Sara Ali","moyenne":15.75,"rang":1}]',
            200,
          ),
          _ => http.Response('[]', 200),
        };
      }),
    );
    addTearDown(apiClient.close);
    final controller = FiliereController(
      repository: FiliereRepository(apiClient: apiClient),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<FiliereController>.value(
        value: controller,
        child: MaterialApp(theme: AppTheme.light, home: const FilieresScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SDDI'), findsOneWidget);
    expect(find.text('ID 7 • Science'), findsOneWidget);
    await tester.tap(find.byTooltip('Voir le classement'));
    await tester.pumpAndSettle();

    expect(find.text('Classement des étudiants'), findsOneWidget);
    expect(find.text('Sara Ali'), findsOneWidget);
    expect(find.text('Étudiant #18'), findsOneWidget);
    expect(find.text('15,75 / 20'), findsOneWidget);
  });

  testWidgets('filiere form validates required fields', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FiliereFormSheet(existingFilieres: const [])),
      ),
    );

    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Le code de la filière est obligatoire.'), findsOneWidget);
    expect(find.text('Le nom de la filière est obligatoire.'), findsOneWidget);
  });
}
