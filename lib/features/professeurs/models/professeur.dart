import '../../../core/network/api_exceptions.dart';

class Professeur {
  const Professeur({
    required this.idProfesseur,
    required this.username,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.role,
    this.specialite,
  });

  final int idProfesseur;
  final String username;
  final String nom;
  final String prenom;
  final String email;
  final String? specialite;
  final String role;

  String get fullName => '$prenom $nom';

  factory Professeur.fromJson(Map<String, dynamic> json) {
    final id = json['idProfesseur'] ?? json['id'];
    final username = json['username'];
    final nom = json['nom'] ?? json['lastNameProfesseur'];
    final prenom = json['prenom'] ?? json['firstNameProfesseur'];
    final email = json['email'] ?? json['emailProfesseur'];
    final specialite = json['specialite'];
    final role = (json['role'] as String?) ?? 'PROFESSEUR';
    if (id is! int ||
        username is! String ||
        nom is! String ||
        prenom is! String ||
        email is! String ||
        (specialite != null && specialite is! String)) {
      throw const ApiFormatException(
        'Les données du professeur ne correspondent pas au format attendu.',
      );
    }

    return Professeur(
      idProfesseur: id,
      username: username,
      nom: nom,
      prenom: prenom,
      email: email,
      specialite: specialite as String?,
      role: role,
    );
  }
}
