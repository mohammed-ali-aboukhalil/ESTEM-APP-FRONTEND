import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../models/admin_account.dart';
import '../models/admin_requests.dart';

class AdminRepository {
  const AdminRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<AdminAccount>> getAdmins() async {
    final response = await apiClient.get('/admins');
    if (response is! List) {
      throw const ApiFormatException(
        'Format de réponse invalide pour les administrateurs : une liste JSON était attendue.',
      );
    }
    return response
        .map((item) => AdminAccount.fromJson(_asObject(item)))
        .toList();
  }

  Future<AdminAccount> createAdmin(AdminCreateRequest request) async {
    final response = await apiClient.post('/admins', request.toJson());
    return AdminAccount.fromJson(_asObject(response));
  }

  Future<AdminAccount> updateAdmin(
    int idAdmin,
    AdminUpdateRequest request,
  ) async {
    final response = await apiClient.put('/admins/$idAdmin', request.toJson());
    return AdminAccount.fromJson(_asObject(response));
  }

  Future<void> deleteAdmin(int idAdmin) async {
    await apiClient.delete('/admins/$idAdmin');
  }

  Map<String, dynamic> _asObject(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const ApiFormatException(
      'Format de réponse invalide : un objet JSON était attendu.',
    );
  }
}
