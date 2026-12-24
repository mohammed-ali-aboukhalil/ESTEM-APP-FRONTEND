import 'package:go_router/go_router.dart';

import '../screens/dashboard_screen.dart';
import '../screens/filieres_screen.dart';
import '../screens/login_screen.dart';
import '../screens/modules_screen.dart';
import '../screens/notes_screen.dart';
import '../screens/professeurs_screen.dart';
import '../screens/students_screen.dart';
import 'widgets/authenticated_shell.dart';

abstract final class AppRoutes {
  static const login = '/login';
  static const dashboard = '/dashboard';
  static const students = '/students';
  static const filieres = '/filieres';
  static const professors = '/professeurs';
  static const modules = '/modules';
  static const notes = '/notes';
}

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.login,
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AuthenticatedShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            builder: (context, state) => DashboardScreen(
              adminName: state.extra as String? ?? 'Administrateur',
            ),
          ),
          GoRoute(
            path: AppRoutes.students,
            builder: (context, state) => const StudentsScreen(),
          ),
          GoRoute(
            path: AppRoutes.filieres,
            builder: (context, state) => const FilieresScreen(),
          ),
          GoRoute(
            path: AppRoutes.professors,
            builder: (context, state) => const ProfesseursScreen(),
          ),
          GoRoute(
            path: AppRoutes.modules,
            builder: (context, state) => const ModulesScreen(),
          ),
          GoRoute(
            path: AppRoutes.notes,
            builder: (context, state) => const NotesScreen(),
          ),
        ],
      ),
    ],
  );
}
