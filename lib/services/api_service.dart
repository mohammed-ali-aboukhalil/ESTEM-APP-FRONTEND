import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiService {
  // Émulateur Android : http://10.0.2.2:8095
  // Chrome / Desktop : http://localhost:8095
  // Téléphone physique : http://IP_LOCALE_DU_PC:8095
  static const String baseUrl = "http://10.0.2.2:8095";

  static String? _accessToken;

  static Map<String, String> get headers => {
    "Content-Type": "application/json",
    "Accept": "application/json",
    if (_accessToken != null) "Authorization": "Bearer $_accessToken",
  };

  static bool get isAuthenticated => _accessToken != null;

  static void logout() {
    _accessToken = null;
  }

  static dynamic _decodeResponse(http.Response response) {
    final body = utf8.decode(response.bodyBytes);

    if (body.isEmpty) return null;

    try {
      return jsonDecode(body);
    } catch (_) {
      return body;
    }
  }

  static String _errorMessage(dynamic data, int statusCode) {
    if (data is Map<String, dynamic>) {
      return data["message"]?.toString() ??
          data["error"]?.toString() ??
          "Erreur HTTP $statusCode";
    }

    return "Erreur HTTP $statusCode";
  }

  static void _checkResponse(http.Response response, dynamic data) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(data, response.statusCode));
    }
  }

  // ==================== AUTHENTIFICATION ADMIN ====================

  static Future<Map<String, dynamic>> loginAdmin(
    String username,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse("$baseUrl/auth/login"),
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
      body: jsonEncode({"username": username, "password": password}),
    );

    final data = _decodeResponse(response);

    if (response.statusCode == 200 &&
        data is Map<String, dynamic> &&
        data["success"] == true &&
        data["role"] == "ADMIN" &&
        data["accessToken"] != null) {
      _accessToken = data["accessToken"].toString();
      return data;
    }

    throw Exception(
      data is Map<String, dynamic>
          ? data["message"] ?? "Accès refusé : Admin uniquement"
          : "Identifiants incorrects ou réponse invalide",
    );
  }

  // ==================== GET LIST ====================

  static Future<List<dynamic>> getList(String endpoint) async {
    final response = await http.get(
      Uri.parse("$baseUrl$endpoint"),
      headers: headers,
    );

    final data = _decodeResponse(response);
    _checkResponse(response, data);

    if (data is List) return data;

    throw Exception(
      "Format de réponse invalide pour $endpoint : une liste JSON était attendue.",
    );
  }

  // ==================== GET OBJECT ====================

  static Future<Map<String, dynamic>> getObject(String endpoint) async {
    final response = await http.get(
      Uri.parse("$baseUrl$endpoint"),
      headers: headers,
    );

    final data = _decodeResponse(response);
    _checkResponse(response, data);

    if (data is Map<String, dynamic>) return data;

    throw Exception(
      "Format de réponse invalide pour $endpoint : un objet JSON était attendu.",
    );
  }

  // ==================== POST ====================

  static Future<void> postItem(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final response = await http.post(
      Uri.parse("$baseUrl$endpoint"),
      headers: headers,
      body: jsonEncode(body),
    );

    final data = _decodeResponse(response);
    _checkResponse(response, data);
  }

  // ==================== PUT ====================

  static Future<void> putItem(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final response = await http.put(
      Uri.parse("$baseUrl$endpoint"),
      headers: headers,
      body: jsonEncode(body),
    );

    final data = _decodeResponse(response);
    _checkResponse(response, data);
  }

  // ==================== DELETE ====================

  static Future<void> deleteItem(String endpoint) async {
    final response = await http.delete(
      Uri.parse("$baseUrl$endpoint"),
      headers: headers,
    );

    final data = _decodeResponse(response);
    _checkResponse(response, data);
  }
}
