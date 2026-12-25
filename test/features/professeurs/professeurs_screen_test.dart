import 'dart:convert';

import 'package:estem_admin_app/app/theme/app_theme.dart';
import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/professeurs/data/professeur_repository.dart';
import 'package:estem_admin_app/features/professeurs/presentation/professeur_controller.dart';
import 'package:estem_admin_app/features/professeurs/presentation/professeur_form_sheet.dart';
import 'package:estem_admin_app/screens/professeurs_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows professor identity and filters cards by search', (
    tester,
  ) async {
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

    await tester.pumpWidget(
      ChangeNotifierProvider<ProfesseurController>.value(
        value: controller,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ProfesseursScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sara Ali'), findsOneWidget);
    expect(find.text('prof.sara'), findsOneWidget);
    expect(find.text('sara@example.test'), findsOneWidget);
    expect(find.text('Spécialité : Mathematiques'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Youssef');
    await tester.pumpAndSettle();
    expect(find.text('Youssef Naji'), findsOneWidget);
    expect(find.text('Sara Ali'), findsNothing);
  });

  testWidgets('create form validates fields and masks password', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ProfesseurFormSheet())),
    );

    final formFields = tester.widgetList<TextFormField>(
      find.byType(TextFormField),
    );
    expect(formFields, hasLength(6));
    final textFields = tester.widgetList<TextField>(find.byType(TextField));
    expect(textFields.elementAt(1).obscureText, isTrue);

    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Le nom d’utilisateur est obligatoire.'), findsOneWidget);
    expect(find.text('Le mot de passe est obligatoire.'), findsOneWidget);
    expect(find.text('Le nom est obligatoire.'), findsOneWidget);
    expect(find.text('Le prénom est obligatoire.'), findsOneWidget);
    expect(find.text('L’email est obligatoire.'), findsOneWidget);
    expect(find.text('La spécialité est obligatoire.'), findsOneWidget);
  });
}
