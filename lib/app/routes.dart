import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/admins/data/admin_repository.dart';
import '../features/admins/presentation/admin_controller.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/auth/presentation/session_gate_screen.dart';
import '../features/dashboard/data/dashboard_repository.dart';
import '../features/dashboard/presentation/dashboard_controller.dart';
import '../features/filieres/data/filiere_repository.dart';
import '../features/filieres/presentation/filiere_controller.dart';
import '../features/modules/data/module_repository.dart';
import '../features/modules/presentation/module_controller.dart';
import '../features/notes/data/note_repository.dart';
import '../features/notes/presentation/note_controller.dart';
import '../features/professeurs/data/professeur_repository.dart';
import '../features/professeurs/presentation/professeur_controller.dart';
import '../features/students/data/student_repository.dart';
import '../features/students/presentation/student_controller.dart';
import '../services/api_service.dart';
import '../screens/dashboard_screen.dart';
import '../screens/admins_screen.dart';
import '../screens/filieres_screen.dart';
import '../screens/login_screen.dart';
import '../screens/modules_screen.dart';
import '../screens/notes_screen.dart';
import '../screens/professeurs_screen.dart';
import '../screens/students_screen.dart';
import 'widgets/authenticated_shell.dart';

abstract final class AppRoutes {
  static const boot = '/boot';
  static const login = '/login';
  static const dashboard = '/dashboard';
  static const students = '/students';
  static const filieres = '/filieres';
  static const professors = '/professeurs';
  static const modules = '/modules';
  static const notes = '/notes';
  static const admins = '/admins';
}

GoRouter createAppRouter(AuthController authController) {
  return GoRouter(
    initialLocation: AppRoutes.boot,
    refreshListenable: authController,
    redirect: (context, state) {
      final path = state.uri.path;
      final isBootRoute = path == AppRoutes.boot;
      final isLoginRoute = path == AppRoutes.login;

      switch (authController.status) {
        case AuthStatus.restoring:
        case AuthStatus.restoreUnavailable:
          return isBootRoute ? null : AppRoutes.boot;
        case AuthStatus.unauthenticated:
          return isLoginRoute ? null : AppRoutes.login;
        case AuthStatus.authenticated:
          return isBootRoute || isLoginRoute ? AppRoutes.dashboard : null;
      }
    },
    routes: [
      GoRoute(
        path: AppRoutes.boot,
        builder: (context, state) => const SessionGateScreen(),
      ),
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
            builder: (context, state) {
              final admin = authController.admin;
              return ChangeNotifierProvider(
                create: (_) => DashboardController(
                  repository: DashboardRepository(
                    apiClient: ApiService.apiClient,
                  ),
                ),
                child: DashboardScreen(
                  adminName:
                      admin?.nomComplet ?? admin?.username ?? 'Administrateur',
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.students,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => StudentController(
                repository: StudentRepository(apiClient: ApiService.apiClient),
              ),
              child: const StudentsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.filieres,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => FiliereController(
                repository: FiliereRepository(apiClient: ApiService.apiClient),
              ),
              child: const FilieresScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.professors,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => ProfesseurController(
                repository: ProfesseurRepository(
                  apiClient: ApiService.apiClient,
                ),
              ),
              child: const ProfesseursScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.modules,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => ModuleController(
                moduleRepository: ModuleRepository(
                  apiClient: ApiService.apiClient,
                ),
                filiereRepository: FiliereRepository(
                  apiClient: ApiService.apiClient,
                ),
                professeurRepository: ProfesseurRepository(
                  apiClient: ApiService.apiClient,
                ),
              ),
              child: const ModulesScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.notes,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => NoteController(
                noteRepository: NoteRepository(apiClient: ApiService.apiClient),
                studentRepository: StudentRepository(
                  apiClient: ApiService.apiClient,
                ),
                moduleRepository: ModuleRepository(
                  apiClient: ApiService.apiClient,
                ),
              ),
              child: const NotesScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.admins,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => AdminController(
                repository: AdminRepository(apiClient: ApiService.apiClient),
              ),
              child: const AdminsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
}
