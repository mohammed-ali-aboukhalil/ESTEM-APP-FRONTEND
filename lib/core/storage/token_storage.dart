import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../network/api_exceptions.dart';

abstract interface class TokenStore {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();
}

class TokenStorageException extends ApiException {
  const TokenStorageException(super.message);
}

class TokenStorage implements TokenStore {
  TokenStorage({FlutterSecureStorage? secureStorage})
    : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _tokenKey = 'estem_admin_access_token';

  final FlutterSecureStorage _secureStorage;

  @override
  Future<String?> readToken() async {
    try {
      return await _secureStorage.read(key: _tokenKey);
    } on PlatformException {
      throw const TokenStorageException(
        'Impossible de lire la session sécurisée.',
      );
    } on MissingPluginException {
      throw const TokenStorageException(
        'Le stockage sécurisé est indisponible sur cet appareil.',
      );
    }
  }

  @override
  Future<void> writeToken(String token) async {
    try {
      await _secureStorage.write(key: _tokenKey, value: token);
    } on PlatformException {
      throw const TokenStorageException(
        'Impossible de sauvegarder la session sécurisée.',
      );
    } on MissingPluginException {
      throw const TokenStorageException(
        'Le stockage sécurisé est indisponible sur cet appareil.',
      );
    }
  }

  @override
  Future<void> deleteToken() async {
    try {
      await _secureStorage.delete(key: _tokenKey);
    } on PlatformException {
      throw const TokenStorageException(
        'Impossible de supprimer la session sécurisée.',
      );
    } on MissingPluginException {
      throw const TokenStorageException(
        'Le stockage sécurisé est indisponible sur cet appareil.',
      );
    }
  }
}
