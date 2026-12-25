import 'dart:convert';

import 'package:estem_admin_app/core/network/api_client.dart';
import 'package:estem_admin_app/core/network/api_exceptions.dart';
import 'package:estem_admin_app/features/students/data/student_repository.dart';
import 'package:estem_admin_app/features/students/models/student_requests.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const studentJson = {
    'idStudent': 17,
    'username': 'sara17',
    'firstNameStudent': 'Sara',
    'lastNameStudent': 'Ali',
    'emailStudent': 'sara@example.test',
    'filiere': {
      'idFiliere': 4,
      'codeFiliere': 'GI',
      'nomFiliere': 'Genie Informatique',
    },
  };

  test(
    'loads student and filiere lists using the declared endpoints',
    () async {
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          return switch (request.url.path) {
            '/students' => http.Response(jsonEncode([studentJson]), 200),
            '/filieres' => http.Response(
              '[{"idFiliere":4,"codeFiliere":"GI","nomFiliere":"Genie Informatique"}]',
              200,
            ),
            _ => fail('Unexpected endpoint: ${request.url.path}'),
          };
        }),
      );
      addTearDown(apiClient.close);
      final repository = StudentRepository(apiClient: apiClient);

      final students = await repository.getStudents();
      final filieres = await repository.getFilieres();

      expect(students.single.idStudent, 17);
      expect(students.single.username, 'sara17');
      expect(students.single.fullName, 'Sara Ali');
      expect(students.single.emailStudent, 'sara@example.test');
      expect(students.single.filiere?.nomFiliere, 'Genie Informatique');
      expect(filieres.single.idFiliere, 4);
      expect(filieres.single.codeFiliere, 'GI');
    },
  );

  test('sends only StudentCreateRequest properties in the POST body', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/students');
        expect(jsonDecode(request.body), {
          'username': 'student18',
          'password': 'TemporaryPass1',
          'firstNameStudent': 'Nour',
          'lastNameStudent': 'Hassan',
          'emailStudent': 'nour@example.test',
          'filiere': {'idFiliere': 4},
        });
        return http.Response(jsonEncode(studentJson), 201);
      }),
    );
    addTearDown(apiClient.close);
    final repository = StudentRepository(apiClient: apiClient);

    final student = await repository.createStudent(
      const StudentCreateRequest(
        username: 'student18',
        password: 'TemporaryPass1',
        firstNameStudent: 'Nour',
        lastNameStudent: 'Hassan',
        emailStudent: 'nour@example.test',
        idFiliere: 4,
      ),
    );

    expect(student.idStudent, 17);
  });

  test('sends only StudentUpdateRequest properties in the PUT body', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/students/17');
        expect(jsonDecode(request.body), {
          'firstNameStudent': 'Sara',
          'lastNameStudent': 'Ali',
          'emailStudent': 'sara@example.test',
          'filiere': {'idFiliere': 4},
        });
        return http.Response(jsonEncode(studentJson), 200);
      }),
    );
    addTearDown(apiClient.close);
    final repository = StudentRepository(apiClient: apiClient);

    final student = await repository.updateStudent(
      17,
      const StudentUpdateRequest(
        firstNameStudent: 'Sara',
        lastNameStudent: 'Ali',
        emailStudent: 'sara@example.test',
        idFiliere: 4,
      ),
    );

    expect(student.idStudent, 17);
  });

  test('uses the real student detail and average endpoints', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        return switch (request.url.path) {
          '/students/17' => http.Response(jsonEncode(studentJson), 200),
          '/students/17/moyenne' => http.Response(
            '{"idStudent":17,"nomComplet":"Sara Ali","moyenne":14.25,"statut":"Admis"}',
            200,
          ),
          _ => fail('Unexpected endpoint: ${request.url.path}'),
        };
      }),
    );
    addTearDown(apiClient.close);
    final repository = StudentRepository(apiClient: apiClient);

    final student = await repository.getStudentDetails(17);
    final average = await repository.getStudentAverage(17);

    expect(student.emailStudent, 'sara@example.test');
    expect(average.idStudent, 17);
    expect(average.nomComplet, 'Sara Ali');
    expect(average.moyenne, 14.25);
    expect(average.statut, 'Admis');
  });

  test(
    'deletes a student and surfaces HTTP 409 resource-in-use errors',
    () async {
      var statusCode = 204;
      final apiClient = ApiClient(
        httpClient: MockClient((request) async {
          expect(request.method, 'DELETE');
          expect(request.url.path, '/students/17');
          return statusCode == 204
              ? http.Response('', 204)
              : http.Response(
                  '{"message":"Student has grades attached."}',
                  statusCode,
                );
        }),
      );
      addTearDown(apiClient.close);
      final repository = StudentRepository(apiClient: apiClient);

      await repository.deleteStudent(17);
      statusCode = 409;
      await expectLater(
        repository.deleteStudent(17),
        throwsA(
          isA<ApiConflictException>().having(
            (error) => error.message,
            'message',
            'Student has grades attached.',
          ),
        ),
      );
    },
  );

  test('rejects unexpected list response shapes', () async {
    final apiClient = ApiClient(
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );
    addTearDown(apiClient.close);
    final repository = StudentRepository(apiClient: apiClient);

    await expectLater(
      repository.getStudents(),
      throwsA(isA<ApiFormatException>()),
    );
  });
}
