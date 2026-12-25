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
  static const currentUser = '/auth/me';
  static const professorModules = '/professeurs/me/modules';
  static const professorStudents = '/professeurs/me/etudiants';
  static const professorNotes = '/notes/mine';
  static const studentModules = '/students/me/modules';
  static const studentNotes = '/students/me/notes';
  static const studentAverage = '/students/me/moyenne';
  static const studentRanking = '/students/me/classement';
}
