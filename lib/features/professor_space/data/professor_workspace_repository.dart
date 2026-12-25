import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../../modules/models/module_item.dart';
import '../../notes/data/note_repository.dart';
import '../../notes/models/note_item.dart';
import '../../notes/models/note_requests.dart';
import '../models/professor_student.dart';

class ProfessorWorkspaceRepository {
  ProfessorWorkspaceRepository({required this.apiClient})
    : _noteRepository = NoteRepository(apiClient: apiClient);

  final ApiClient apiClient;
  final NoteRepository _noteRepository;

  Future<List<ModuleItem>> getMyModules() async {
    final response = await apiClient.get(ApiEndpoints.professorModules);
    return _parseList(response, ModuleItem.fromJson, 'modules');
  }

  Future<List<ProfessorStudent>> getMyStudents() async {
    final response = await apiClient.get(ApiEndpoints.professorStudents);
    return _parseList(response, ProfessorStudent.fromJson, 'étudiants');
  }

  Future<List<NoteItem>> getMyNotes() async {
    final response = await apiClient.get(ApiEndpoints.professorNotes);
    return _parseList(response, NoteItem.fromJson, 'notes');
  }

  Future<NoteItem> createNote(NoteCreateRequest request) =>
      _noteRepository.createNote(request);

  Future<NoteItem> updateNote(int idNote, NoteUpdateRequest request) =>
      _noteRepository.updateNote(idNote, request);

  Future<void> deleteNote(int idNote) => _noteRepository.deleteNote(idNote);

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
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiFormatException(
              'Format de réponse invalide : un objet JSON était attendu.',
            );
          }
          return parser(item);
        })
        .toList(growable: false);
  }
}
