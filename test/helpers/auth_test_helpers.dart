import 'dart:convert';

import 'package:estem_admin_app/core/storage/token_storage.dart';

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.token]);

  String? token;
  int deleteCount = 0;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String value) async {
    token = value;
  }

  @override
  Future<void> deleteToken() async {
    deleteCount++;
    token = null;
  }
}

Map<String, dynamic> makeTestProfile(String role) => switch (role) {
  'ADMIN' => {
    'idAdmin': 12,
    'username': 'admin.estem',
    'nom': 'El Amrani',
    'prenom': 'Salma',
    'email': 'salma@example.test',
    'role': role,
  },
  'PROFESSEUR' => {
    'idProfesseur': 34,
    'username': 'prof.bennani',
    'nom': 'Bennani',
    'prenom': 'Youssef',
    'email': 'youssef@example.test',
    'specialite': 'Informatique',
    'role': role,
  },
  'STUDENT' => {
    'idStudent': 87,
    'username': 'etudiant.alaoui',
    'firstNameStudent': 'Meryem',
    'lastNameStudent': 'Alaoui',
    'emailStudent': 'meryem@example.test',
    'filiere': {
      'idFiliere': 4,
      'codeFiliere': 'SDDI',
      'nomFiliere': 'Sciences de Données',
    },
    'role': role,
  },
  _ => {'role': role},
};

Map<String, dynamic> makeTestLoginResponse({
  String role = 'ADMIN',
  String token = 'header.payload.signature',
}) => {
  'success': true,
  'idUser': 7,
  'username': 'login.username',
  'nomComplet': 'Login Name',
  'role': role,
  'accessToken': token,
  'tokenType': 'Bearer',
  'expiresIn': 1800,
};

String makeTestJwt({
  String username = 'admin',
  int userId = 1,
  String role = 'ADMIN',
  int? expiresAt,
}) {
  final header = base64Url
      .encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'})))
      .replaceAll('=', '');
  final payload = base64Url
      .encode(
        utf8.encode(
          jsonEncode({
            'sub': username,
            'userId': userId,
            'role': role,
            'exp':
                expiresAt ??
                DateTime.now().millisecondsSinceEpoch ~/ 1000 + 1800,
          }),
        ),
      )
      .replaceAll('=', '');
  return '$header.$payload.signature';
}
