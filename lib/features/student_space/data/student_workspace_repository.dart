import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../../modules/models/module_item.dart';
import '../../notes/models/note_item.dart';
import '../../students/models/student_average.dart';
import '../models/student_ranking.dart';

class StudentWorkspaceRepository {
  const StudentWorkspaceRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<ModuleItem>> getMyModules() async {
    final response = await apiClient.get(ApiEndpoints.studentModules);
    return _parseList(response, ModuleItem.fromJson, 'modules');
  }

  Future<List<NoteItem>> getMyNotes() async {
    final response = await apiClient.get(ApiEndpoints.studentNotes);
    return _parseList(response, NoteItem.fromJson, 'notes');
  }

  Future<StudentAverage> getMyAverage() async {
    final response = await apiClient.get(ApiEndpoints.studentAverage);
    return StudentAverage.fromJson(_asObject(response, 'moyenne'));
  }

  Future<StudentRanking> getMyRanking() async {
    final response = await apiClient.get(ApiEndpoints.studentRanking);
    return StudentRanking.fromJson(_asObject(response, 'classement'));
  }

  List<T> _parseList<T>(
    Object? response,
    T Function(Map<String, dynamic>) parser,
    String resource,
  ) {
    if (response is! List) {
      throw ApiFormatException(
        'Format de réponse invalide pour $resource : une liste JSON était attendue.',
      );
    }
    return response
        .map((item) => parser(_asObject(item, resource)))
        .toList(growable: false);
  }

  Map<String, dynamic> _asObject(Object? value, String resource) {
    if (value is Map<String, dynamic>) return value;
    throw ApiFormatException(
      'Format de réponse invalide pour $resource : un objet JSON était attendu.',
    );
  }
}
