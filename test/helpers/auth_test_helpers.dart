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
