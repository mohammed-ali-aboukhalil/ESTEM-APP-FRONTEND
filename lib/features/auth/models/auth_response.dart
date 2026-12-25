import '../../../core/network/api_exceptions.dart';

class AuthResponse {
  const AuthResponse({
    required this.success,
    this.message,
    this.idUser,
    this.username,
    this.nomComplet,
    this.role,
    this.accessToken,
    this.tokenType,
    this.expiresIn,
  });

  final bool success;
  final String? message;
  final int? idUser;
  final String? username;
  final String? nomComplet;
  final String? role;
  final String? accessToken;
  final String? tokenType;
  final int? expiresIn;

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final success = json['success'];
    final idUser = json['idUser'];
    final expiresIn = json['expiresIn'];
    if (success is! bool ||
        (idUser != null && idUser is! num) ||
        (expiresIn != null && expiresIn is! num)) {
      throw const ApiFormatException(
        'Le serveur a renvoyé des données de connexion invalides.',
      );
    }

    return AuthResponse(
      success: success,
      message: _stringField(json, 'message'),
      idUser: (idUser as num?)?.toInt(),
      username: _stringField(json, 'username'),
      nomComplet: _stringField(json, 'nomComplet'),
      role: _stringField(json, 'role'),
      accessToken: _stringField(json, 'accessToken'),
      tokenType: _stringField(json, 'tokenType'),
      expiresIn: (expiresIn as num?)?.toInt(),
    );
  }

  static String? _stringField(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value != null && value is! String) {
      throw ApiFormatException('Le champ "$key" de la réponse est invalide.');
    }
    return value as String?;
  }
}
