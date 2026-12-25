import 'dart:convert';

import 'package:estem_admin_app/app/theme/app_theme.dart';
import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/students/data/student_repository.dart';
import 'package:estem_admin_app/features/students/models/filiere.dart';
import 'package:estem_admin_app/features/students/presentation/student_controller.dart';
import 'package:estem_admin_app/features/students/presentation/student_form_sheet.dart';
import 'package:estem_admin_app/screens/students_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows student identity and filters visible cards by search', (
    tester,
  ) async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/students') {
          return http.Response(
            jsonEncode([
              {
                'idStudent': 1,
                'username': 'sara1',
                'firstNameStudent': 'Sara',
                'lastNameStudent': 'Ali',
                'emailStudent': 'sara@example.test',
                'filiere': {
                  'idFiliere': 4,
                  'codeFiliere': 'GI',
                  'nomFiliere': 'Genie Informatique',
                },
              },
              {
                'idStudent': 2,
                'username': 'youssef2',
                'firstNameStudent': 'Youssef',
                'lastNameStudent': 'Naji',
                'emailStudent': 'youssef@example.test',
                'filiere': {
                  'idFiliere': 5,
                  'codeFiliere': 'GE',
                  'nomFiliere': 'Genie Electrique',
                },
              },
            ]),
            200,
          );
        }
        return http.Response(
          '[{"idFiliere":4,"codeFiliere":"GI","nomFiliere":"Genie Informatique"},'
          '{"idFiliere":5,"codeFiliere":"GE","nomFiliere":"Genie Electrique"}]',
          200,
        );
      }),
    );
    addTearDown(apiClient.close);
    final controller = StudentController(
      repository: StudentRepository(apiClient: apiClient),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<StudentController>.value(
        value: controller,
        child: MaterialApp(theme: AppTheme.light, home: const StudentsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sara Ali'), findsOneWidget);
    expect(find.text('sara1'), findsOneWidget);
    expect(find.text('sara@example.test'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'youssef');
    await tester.pumpAndSettle();

    expect(find.text('Youssef Naji'), findsOneWidget);
    expect(find.text('Sara Ali'), findsNothing);
  });

  testWidgets('student form reports required and invalid fields', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StudentFormSheet(
            filieres: const [
              Filiere(
                idFiliere: 4,
                codeFiliere: 'GI',
                nomFiliere: 'Genie Informatique',
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Le nom d’utilisateur est obligatoire.'), findsOneWidget);
    expect(find.text('Le mot de passe est obligatoire.'), findsOneWidget);
    expect(find.text('Le prénom est obligatoire.'), findsOneWidget);
    expect(find.text('Le nom est obligatoire.'), findsOneWidget);
    expect(find.text('L’adresse email est obligatoire.'), findsOneWidget);
    expect(find.text('Sélectionnez une filière.'), findsOneWidget);
  });
}
