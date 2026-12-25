import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../models/professeur.dart';
import '../models/professeur_requests.dart';

class ProfesseurRepository {
  const ProfesseurRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<Professeur>> getProfesseurs() async {
    final response = await apiClient.get('/professeurs');
    if (response is! List) {
      throw const ApiFormatException(
        'Format de réponse invalide pour les professeurs : une liste JSON était attendue.',
      );
    }
    return response
        .map((item) => Professeur.fromJson(_asObject(item)))
        .toList();
  }

  Future<Professeur> createProfesseur(ProfesseurCreateRequest request) async {
    final response = await apiClient.post('/professeurs', request.toJson());
    return Professeur.fromJson(_asObject(response));
  }

  Future<Professeur> updateProfesseur(
    int idProfesseur,
    ProfesseurUpdateRequest request,
  ) async {
    final response = await apiClient.put(
      '/professeurs/$idProfesseur',
      request.toJson(),
    );
    return Professeur.fromJson(_asObject(response));
  }

  Future<void> deleteProfesseur(int idProfesseur) async {
    await apiClient.delete('/professeurs/$idProfesseur');
  }

  Map<String, dynamic> _asObject(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const ApiFormatException(
      'Format de réponse invalide : un objet JSON était attendu.',
    );
  }
}
