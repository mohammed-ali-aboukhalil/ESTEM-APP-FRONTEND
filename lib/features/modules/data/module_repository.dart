import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../models/module_item.dart';
import '../models/module_requests.dart';

class ModuleRepository {
  const ModuleRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<ModuleItem>> getModules() async {
    final response = await apiClient.get('/modules');
    if (response is! List) {
      throw const ApiFormatException(
        'Format de réponse invalide pour les modules : une liste JSON était attendue.',
      );
    }
    return response
        .map((item) => ModuleItem.fromJson(_asObject(item)))
        .toList();
  }

  Future<ModuleItem> createModule(ModuleCreateRequest request) async {
    final response = await apiClient.post('/modules', request.toJson());
    return ModuleItem.fromJson(_asObject(response));
  }

  Future<ModuleItem> updateModule(
    int idModule,
    ModuleUpdateRequest request,
  ) async {
    final response = await apiClient.put(
      '/modules/$idModule',
      request.toJson(),
    );
    return ModuleItem.fromJson(_asObject(response));
  }

  Future<void> deleteModule(int idModule) async {
    await apiClient.delete('/modules/$idModule');
  }

  Map<String, dynamic> _asObject(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const ApiFormatException(
      'Format de réponse invalide : un objet JSON était attendu.',
    );
  }
}
