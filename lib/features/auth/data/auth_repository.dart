import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/storage/token_storage.dart';
import '../models/auth_response.dart';
import '../models/user_session.dart';

class AuthRepository {
  AuthRepository({required this.apiClient, required this.tokenStore});

  final ApiClient apiClient;
  final TokenStore tokenStore;

  Future<UserSession> login(String username, String password) async {
    final data = await apiClient.post(ApiEndpoints.login, {
      'username': username,
      'password': password,
    });
    if (data is! Map<String, dynamic>) {
      throw const ApiFormatException(
        'Le serveur a renvoyé une réponse de connexion invalide.',
      );
    }

    final response = AuthResponse.fromJson(data);
    if (!response.success) {
      throw ApiUnauthorizedException(
        response.message ?? 'Identifiants incorrects.',
      );
    }
    final token = response.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiFormatException(
        'La réponse de connexion ne contient pas de jeton d’accès.',
      );
    }

    await tokenStore.writeToken(token);
    try {
      return await _fetchCurrentUser(token);
    } on ApiException {
      await tokenStore.deleteToken();
      rethrow;
    }
  }

  Future<UserSession?> restoreSession() async {
    final token = await tokenStore.readToken();
    if (token == null || token.isEmpty) return null;

    try {
      return await _fetchCurrentUser(token);
    } on UnsupportedUserRoleException {
      await tokenStore.deleteToken();
      rethrow;
    } on ApiUnauthorizedException {
      if (!apiClient.hasUnauthorizedHandler) {
        await tokenStore.deleteToken();
      }
      return null;
    } on ApiForbiddenException {
      await tokenStore.deleteToken();
      return null;
    }
  }

  Future<void> logout() => tokenStore.deleteToken();

  Future<UserSession> _fetchCurrentUser(String token) async {
    final result = await apiClient.get(ApiEndpoints.currentUser);
    if (result is! Map<String, dynamic>) {
      throw const ApiFormatException(
        'Le profil renvoyé par le serveur est invalide.',
      );
    }

    return UserSession.fromProfileJson(result, accessToken: token);
  }
}
