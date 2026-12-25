import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../../students/models/filiere.dart';
import '../models/classement_entry.dart';
import '../models/filiere_request.dart';

class FiliereRepository {
  const FiliereRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<Filiere>> getFilieres() async {
    final response = await apiClient.get('/filieres');
    if (response is! List) {
      throw const ApiFormatException(
        'Format de réponse invalide pour les filières : une liste JSON était attendue.',
      );
    }
    return response.map((item) => Filiere.fromJson(_asObject(item))).toList();
  }

  Future<Filiere> createFiliere(FiliereRequest request) async {
    final response = await apiClient.post('/filieres', request.toJson());
    return Filiere.fromJson(_asObject(response));
  }

  Future<Filiere> updateFiliere(int idFiliere, FiliereRequest request) async {
    final response = await apiClient.put(
      '/filieres/$idFiliere',
      request.toJson(),
    );
    return Filiere.fromJson(_asObject(response));
  }

  Future<void> deleteFiliere(int idFiliere) async {
    await apiClient.delete('/filieres/$idFiliere');
  }

  Future<List<ClassementEntry>> getClassement(int idFiliere) async {
    final response = await apiClient.get('/filieres/$idFiliere/classement');
    if (response is! List) {
      throw const ApiFormatException(
        'Format de réponse invalide pour le classement : une liste JSON était attendue.',
      );
    }
    return response
        .map((item) => ClassementEntry.fromJson(_asObject(item)))
        .toList();
  }

  Map<String, dynamic> _asObject(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const ApiFormatException(
      'Format de réponse invalide : un objet JSON était attendu.',
    );
  }
}
