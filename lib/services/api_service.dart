import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exceptions.dart';
import '../core/storage/token_storage.dart';

class ApiService {
  static const String baseUrl = ApiConstants.baseUrl;

  static final TokenStorage tokenStorage = TokenStorage();
  static final ApiClient apiClient = ApiClient(
    tokenProvider: tokenStorage.readToken,
  );

  static void close() {
    apiClient.close();
  }

  static Future<List<dynamic>> getList(String endpoint) async {
    final data = await apiClient.get(endpoint);
    if (data is List) return data;

    throw ApiFormatException(
      'Format de réponse invalide pour $endpoint : une liste JSON était attendue.',
    );
  }

  static Future<Map<String, dynamic>> getObject(String endpoint) async {
    final data = await apiClient.get(endpoint);
    if (data is Map<String, dynamic>) return data;

    throw ApiFormatException(
      'Format de réponse invalide pour $endpoint : un objet JSON était attendu.',
    );
  }

  static Future<void> postItem(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    await apiClient.post(endpoint, body);
  }

  static Future<void> putItem(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    await apiClient.put(endpoint, body);
  }

  static Future<void> deleteItem(String endpoint) async {
    await apiClient.delete(endpoint);
  }
}
