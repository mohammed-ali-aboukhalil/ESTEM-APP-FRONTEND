import '../../../core/network/api_exceptions.dart';

class AdminAccount {
  const AdminAccount({
    required this.idAdmin,
    required this.username,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.role,
  });

  final int idAdmin;
  final String username;
  final String nom;
  final String prenom;
  final String email;
  final String? role;

  String get fullName => '$prenom $nom'.trim();

  factory AdminAccount.fromJson(Map<String, dynamic> json) {
    final idAdmin = json['idAdmin'];
    final username = json['username'];
    final nom = json['nom'];
    final prenom = json['prenom'];
    final email = json['email'];
    final role = json['role'];
    if (idAdmin is! int ||
        username is! String ||
        nom is! String ||
        prenom is! String ||
        email is! String ||
        (role != null && role is! String)) {
      throw const ApiFormatException(
        'Les données de l’administrateur ne correspondent pas au format attendu.',
      );
    }

    return AdminAccount(
      idAdmin: idAdmin,
      username: username,
      nom: nom,
      prenom: prenom,
      email: email,
      role: role as String?,
    );
  }
}
