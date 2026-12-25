abstract final class ApiConstants {
  static const defaultBaseUrl = 'http://10.0.2.2:8095';
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: defaultBaseUrl,
  );
  static const requestTimeout = Duration(seconds: 15);
}

abstract final class ApiEndpoints {
  static const login = '/auth/login';
}
