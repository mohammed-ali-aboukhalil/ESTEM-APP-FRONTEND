import 'dart:convert';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/storage/token_storage.dart';
import '../models/auth_response.dart';
import '../models/auth_user.dart';

class AuthRepository {
  AuthRepository({required this.apiClient, required this.tokenStore});

  static const _sessionValidationEndpoint = '/students/stats';

  final ApiClient apiClient;
  final TokenStore tokenStore;

  Future<AuthUser> login(String username, String password) async {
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
    if (response.role != 'ADMIN') {
      throw const ApiForbiddenException('Accès réservé aux administrateurs.');
    }

    final token = response.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiFormatException(
        'La réponse de connexion ne contient pas de jeton d’accès.',
      );
    }

    await tokenStore.writeToken(token);
    return AuthUser.fromResponse(response);
  }

  Future<AuthUser?> restoreSession() async {
    final token = await tokenStore.readToken();
    if (token == null || token.isEmpty) return null;

    final claims = _readClaims(token);
    if (claims == null ||
        claims.role != 'ADMIN' ||
        claims.expiresAt <= DateTime.now().millisecondsSinceEpoch ~/ 1000) {
      await tokenStore.deleteToken();
      return null;
    }

    try {
      final result = await apiClient.get(_sessionValidationEndpoint);
      if (result is! Map<String, dynamic>) {
        throw const ApiFormatException(
          'La validation de session a renvoyé une réponse invalide.',
        );
      }
    } on ApiUnauthorizedException {
      if (!apiClient.hasUnauthorizedHandler) {
        await tokenStore.deleteToken();
      }
      return null;
    } on ApiForbiddenException {
      await tokenStore.deleteToken();
      return null;
    }

    return AuthUser(
      idUser: claims.userId,
      username: claims.username,
      role: claims.role,
    );
  }

  Future<void> logout() => tokenStore.deleteToken();

  _JwtClaims? _readClaims(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;

    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final claims = jsonDecode(payload);
      if (claims is! Map<String, dynamic>) return null;

      final subject = claims['sub'];
      final userId = claims['userId'];
      final role = claims['role'];
      final expiration = claims['exp'];
      if (subject is! String ||
          userId is! num ||
          role is! String ||
          expiration is! num) {
        return null;
      }
      return _JwtClaims(
        username: subject,
        userId: userId.toInt(),
        role: role,
        expiresAt: expiration.toInt(),
      );
    } on FormatException {
      return null;
    }
  }
}

class _JwtClaims {
  const _JwtClaims({
    required this.username,
    required this.userId,
    required this.role,
    required this.expiresAt,
  });

  final String username;
  final int userId;
  final String role;
  final int expiresAt;
}
