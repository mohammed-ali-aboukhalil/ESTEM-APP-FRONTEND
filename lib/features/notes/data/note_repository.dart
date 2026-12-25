import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../models/note_item.dart';
import '../models/note_requests.dart';

class NoteRepository {
  const NoteRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<NoteItem>> getNotes() async {
    final response = await apiClient.get('/notes');
    if (response is! List) {
      throw const ApiFormatException(
        'Format de réponse invalide pour les notes : une liste JSON était attendue.',
      );
    }
    return response.map((item) => NoteItem.fromJson(_asObject(item))).toList();
  }

  Future<NoteItem> createNote(NoteCreateRequest request) async {
    final response = await apiClient.post('/notes', request.toJson());
    return NoteItem.fromJson(_asObject(response));
  }

  Future<NoteItem> updateNote(int idNote, NoteUpdateRequest request) async {
    final response = await apiClient.put('/notes/$idNote', request.toJson());
    return NoteItem.fromJson(_asObject(response));
  }

  Future<void> deleteNote(int idNote) async {
    await apiClient.delete('/notes/$idNote');
  }

  Map<String, dynamic> _asObject(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const ApiFormatException(
      'Format de réponse invalide : un objet JSON était attendu.',
    );
  }
}
