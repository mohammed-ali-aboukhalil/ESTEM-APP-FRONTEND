import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/filieres/data/filiere_repository.dart';
import 'package:estem_admin_app/features/modules/data/module_repository.dart';
import 'package:estem_admin_app/features/modules/presentation/module_controller.dart';
import 'package:estem_admin_app/features/professeurs/data/professeur_repository.dart';
import 'package:estem_admin_app/screens/modules_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows module data and searches locally', (tester) async {
    final controller = _controller(
      MockClient((request) async {
        return switch (request.url.path) {
          '/modules' => http.Response(
            '[{"idModule":8,"nomModule":"Algorithmique","coefficient":2.5,'
            '"idFiliere":7,"nomFiliere":"Data Science",'
            '"idProfesseur":12,"nomProfesseur":"Ali"}]',
            200,
          ),
          '/filieres' => http.Response(
            '[{"idFiliere":7,"codeFiliere":"DS","nomFiliere":"Data Science"}]',
            200,
          ),
          '/professeurs' => http.Response(
            '[{"idProfesseur":12,"username":"ali","nom":"Ali","prenom":"Sara",'
            '"email":"ali@example.test","specialite":"Statistics",'
            '"role":"PROFESSEUR"}]',
            200,
          ),
          _ => fail('Unexpected endpoint: ${request.url.path}'),
        };
      }),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    expect(find.text('Algorithmique'), findsOneWidget);
    expect(find.textContaining('Coefficient 2,5'), findsOneWidget);
    expect(find.textContaining('Data Science'), findsOneWidget);
    expect(find.textContaining('Sara Ali'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'unknown module');
    await tester.pumpAndSettle();
    expect(
      find.text('Aucun module ne correspond à la recherche.'),
      findsOneWidget,
    );
  });

  testWidgets('shows an empty state and allows retry after a load error', (
    tester,
  ) async {
    var moduleRequestCount = 0;
    final controller = _controller(
      MockClient((request) async {
        if (request.url.path == '/modules') {
          moduleRequestCount++;
          if (moduleRequestCount == 1) {
            return http.Response('{"message":"Service indisponible"}', 500);
          }
        }
        return http.Response('[]', 200);
      }),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    expect(find.text('Service indisponible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(moduleRequestCount, 2);
    expect(find.text('Aucun module disponible.'), findsOneWidget);
  });
}

ModuleController _controller(http.Client client) {
  final apiClient = ApiClient(httpClient: client);
  return ModuleController(
    moduleRepository: ModuleRepository(apiClient: apiClient),
    filiereRepository: FiliereRepository(apiClient: apiClient),
    professeurRepository: ProfesseurRepository(apiClient: apiClient),
  );
}

Widget _app(ModuleController controller) {
  return ChangeNotifierProvider.value(
    value: controller,
    child: const MaterialApp(home: ModulesScreen()),
  );
}
