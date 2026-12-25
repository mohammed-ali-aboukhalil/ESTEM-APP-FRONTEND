import '../../../core/network/api_exceptions.dart';
import '../../students/models/filiere.dart';

class UserSession {
  const UserSession({
    required this.idUser,
    required this.username,
    required this.nomComplet,
    required this.role,
    required this.accessToken,
    required this.prenom,
    required this.nom,
    required this.email,
    this.specialite,
    this.filiere,
  });

  final int idUser;
  final String username;
  final String nomComplet;
  final String role;
  final String accessToken;
  final String prenom;
  final String nom;
  final String email;
  final String? specialite;
  final Filiere? filiere;

  factory UserSession.fromProfileJson(
    Map<String, dynamic> json, {
    required String accessToken,
  }) {
    final role = _requiredString(json, 'role');
    final (
      idKey,
      firstNameKey,
      lastNameKey,
      emailKey,
      specialtyKey,
    ) = switch (role) {
      'ADMIN' => ('idAdmin', 'prenom', 'nom', 'email', null),
      'PROFESSEUR' => ('idProfesseur', 'prenom', 'nom', 'email', 'specialite'),
      'STUDENT' => (
        'idStudent',
        'firstNameStudent',
        'lastNameStudent',
        'emailStudent',
        null,
      ),
      _ => throw UnsupportedUserRoleException(role),
    };

    final id = json[idKey];
    if (id is! num) {
      throw ApiFormatException(
        'Le profil $role ne contient pas un identifiant valide.',
      );
    }

    final firstName = _requiredString(json, firstNameKey);
    final lastName = _requiredString(json, lastNameKey);
    final specialtyValue = specialtyKey == null ? null : json[specialtyKey];
    if (specialtyValue != null && specialtyValue is! String) {
      throw ApiFormatException(
        'Le profil $role contient une spécialité invalide.',
      );
    }
    final filiereValue = role == 'STUDENT' ? json['filiere'] : null;
    if (filiereValue != null && filiereValue is! Map<String, dynamic>) {
      throw const ApiFormatException(
        'Le profil STUDENT contient une filière invalide.',
      );
    }

    return UserSession(
      idUser: id.toInt(),
      username: _requiredString(json, 'username'),
      nomComplet: '$firstName $lastName'.trim(),
      role: role,
      accessToken: accessToken,
      prenom: firstName,
      nom: lastName,
      email: _requiredString(json, emailKey),
      specialite: specialtyValue as String?,
      filiere: filiereValue == null
          ? null
          : Filiere.fromJson(filiereValue as Map<String, dynamic>),
    );
  }

  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! String || value.trim().isEmpty) {
      throw ApiFormatException(
        'Le profil ne contient pas de valeur valide pour "$key".',
      );
    }
    return value;
  }
}

class UnsupportedUserRoleException extends ApiException {
  UnsupportedUserRoleException(String role)
    : super('Le rôle "$role" n’est pas pris en charge par cette application.');
}
