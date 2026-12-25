import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/features/students/data/student_repository.dart';
import 'package:estem_admin_app/features/students/presentation/student_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('filters loaded students by name, username, email, and filiere', () async {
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
    await controller.load();

    controller.setSearchQuery('SARA@EXAMPLE');
    expect(controller.filteredStudents.map((student) => student.idStudent), [
      1,
    ]);

    controller.setSearchQuery('youssef2');
    expect(controller.filteredStudents.map((student) => student.idStudent), [
      2,
    ]);

    controller.setSearchQuery('');
    controller.setFiliereFilter(4);
    expect(controller.filteredStudents.map((student) => student.idStudent), [
      1,
    ]);

    controller.setSearchQuery('youssef');
    expect(controller.filteredStudents, isEmpty);
  });
}
