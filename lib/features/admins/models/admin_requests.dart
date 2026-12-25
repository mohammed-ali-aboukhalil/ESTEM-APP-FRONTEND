class AdminCreateRequest {
  const AdminCreateRequest({
    required this.username,
    required this.password,
    required this.nom,
    required this.prenom,
    required this.email,
  });

  final String username;
  final String password;
  final String nom;
  final String prenom;
  final String email;

  Map<String, dynamic> toJson() => {
    'username': username,
    'password': password,
    'nom': nom,
    'prenom': prenom,
    'email': email,
  };
}

class AdminUpdateRequest {
  const AdminUpdateRequest({
    required this.nom,
    required this.prenom,
    required this.email,
  });

  final String nom;
  final String prenom;
  final String email;

  Map<String, dynamic> toJson() => {
    'nom': nom,
    'prenom': prenom,
    'email': email,
  };
}
