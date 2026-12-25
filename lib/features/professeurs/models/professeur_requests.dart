class ProfesseurCreateRequest {
  const ProfesseurCreateRequest({
    required this.username,
    required this.password,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.specialite,
  });

  final String username;
  final String password;
  final String nom;
  final String prenom;
  final String email;
  final String specialite;

  Map<String, dynamic> toJson() => {
    'username': username,
    'password': password,
    'nom': nom,
    'prenom': prenom,
    'email': email,
    'specialite': specialite,
  };
}

class ProfesseurUpdateRequest {
  const ProfesseurUpdateRequest({
    required this.nom,
    required this.prenom,
    required this.email,
    required this.specialite,
  });

  final String nom;
  final String prenom;
  final String email;
  final String specialite;

  Map<String, dynamic> toJson() => {
    'nom': nom,
    'prenom': prenom,
    'email': email,
    'specialite': specialite,
  };
}
