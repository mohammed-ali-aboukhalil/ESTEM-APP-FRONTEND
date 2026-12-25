import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../models/filiere.dart';
import '../models/student.dart';
import '../models/student_average.dart';
import '../models/student_requests.dart';

class StudentRepository {
  const StudentRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<Student>> getStudents() async {
    final response = await apiClient.get('/students');
    if (response is! List) {
      throw const ApiFormatException(
        'Format de réponse invalide pour les étudiants : une liste JSON était attendue.',
      );
    }
    return response.map((item) => Student.fromJson(_asObject(item))).toList();
  }

  Future<List<Filiere>> getFilieres() async {
    final response = await apiClient.get('/filieres');
    if (response is! List) {
      throw const ApiFormatException(
        'Format de réponse invalide pour les filières : une liste JSON était attendue.',
      );
    }
    return response.map((item) => Filiere.fromJson(_asObject(item))).toList();
  }

  Future<Student> getStudentDetails(int idStudent) async {
    final response = await apiClient.get('/students/$idStudent');
    return Student.fromJson(_asObject(response));
  }

  Future<StudentAverage> getStudentAverage(int idStudent) async {
    final response = await apiClient.get('/students/$idStudent/moyenne');
    return StudentAverage.fromJson(_asObject(response));
  }

  Future<Student> createStudent(StudentCreateRequest request) async {
    final response = await apiClient.post('/students', request.toJson());
    return Student.fromJson(_asObject(response));
  }

  Future<Student> updateStudent(
    int idStudent,
    StudentUpdateRequest request,
  ) async {
    final response = await apiClient.put(
      '/students/$idStudent',
      request.toJson(),
    );
    return Student.fromJson(_asObject(response));
  }

  Future<void> deleteStudent(int idStudent) async {
    await apiClient.delete('/students/$idStudent');
  }

  Map<String, dynamic> _asObject(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const ApiFormatException(
      'Format de réponse invalide : un objet JSON était attendu.',
    );
  }
}
