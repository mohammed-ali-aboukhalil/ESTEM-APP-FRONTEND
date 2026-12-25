import 'auth_response.dart';

class AuthUser {
  const AuthUser({
    required this.role,
    this.idUser,
    this.username,
    this.nomComplet,
  });

  final int? idUser;
  final String? username;
  final String? nomComplet;
  final String role;

  factory AuthUser.fromResponse(AuthResponse response) {
    return AuthUser(
      idUser: response.idUser,
      username: response.username,
      nomComplet: response.nomComplet,
      role: response.role!,
    );
  }
}
