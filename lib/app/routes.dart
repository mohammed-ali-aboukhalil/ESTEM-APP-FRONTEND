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
import '../features/professor_space/data/professor_workspace_repository.dart';
import '../features/professor_space/presentation/professor_workspace_controller.dart';
import '../features/student_space/data/student_workspace_repository.dart';
import '../features/student_space/presentation/student_workspace_controller.dart';
import '../features/students/data/student_repository.dart';
import '../features/students/presentation/student_controller.dart';
import '../core/network/api_client.dart';
import '../services/api_service.dart';
import '../screens/dashboard_screen.dart';
import '../screens/admins_screen.dart';
import '../screens/filieres_screen.dart';
import '../screens/login_screen.dart';
import '../screens/modules_screen.dart';
import '../screens/notes_screen.dart';
import '../screens/professeurs_screen.dart';
import '../screens/professor_dashboard_screen.dart';
import '../screens/professor_modules_screen.dart';
import '../screens/professor_notes_screen.dart';
import '../screens/professor_profile_screen.dart';
import '../screens/professor_students_screen.dart';
import '../screens/student_dashboard_screen.dart';
import '../screens/student_modules_screen.dart';
import '../screens/student_notes_screen.dart';
import '../screens/student_average_screen.dart';
import '../screens/student_ranking_screen.dart';
import '../screens/student_profile_screen.dart';
import '../screens/students_screen.dart';
import 'widgets/authenticated_shell.dart';
import 'widgets/professor_shell.dart';
import 'widgets/student_shell.dart';

abstract final class AppRoutes {
  static const boot = '/boot';
  static const login = '/login';
  static const dashboard = '/dashboard';
  static const professorDashboard = '/professeur';
  static const professorModules = '/professeur/modules';
  static const professorStudents = '/professeur/etudiants';
  static const professorNotes = '/professeur/notes';
  static const professorProfile = '/professeur/profil';
  static const studentDashboard = '/etudiant';
  static const studentModules = '/etudiant/modules';
  static const studentNotes = '/etudiant/notes';
  static const studentAverage = '/etudiant/moyenne';
  static const studentRanking = '/etudiant/classement';
  static const studentProfile = '/etudiant/profil';
  static const students = '/students';
  static const filieres = '/filieres';
  static const professors = '/professeurs';
  static const modules = '/modules';
  static const notes = '/notes';
  static const admins = '/admins';

  static const professorRoutes = [
    professorDashboard,
    professorModules,
    professorStudents,
    professorNotes,
    professorProfile,
  ];

  static const studentRoutes = [
    studentDashboard,
    studentModules,
    studentNotes,
    studentAverage,
    studentRanking,
    studentProfile,
  ];

  static String? homeForRole(String? role) => switch (role) {
    'ADMIN' => dashboard,
    'PROFESSEUR' => professorDashboard,
    'STUDENT' => studentDashboard,
    _ => null,
  };
}

GoRouter createAppRouter(
  AuthController authController, {
  ApiClient? apiClient,
}) {
  final client = apiClient ?? ApiService.apiClient;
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
          final home = AppRoutes.homeForRole(authController.userSession?.role);
          if (home == null) return AppRoutes.login;
          if (isBootRoute || isLoginRoute) return home;
          if (home == AppRoutes.dashboard) {
            return AppRoutes.professorRoutes.contains(path) ||
                    AppRoutes.studentRoutes.contains(path)
                ? home
                : null;
          }
          if (home == AppRoutes.professorDashboard) {
            return AppRoutes.professorRoutes.contains(path) ? null : home;
          }
          return AppRoutes.studentRoutes.contains(path) ? null : home;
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
        builder: (context, state, child) => ChangeNotifierProvider(
          create: (_) => StudentWorkspaceController(
            repository: StudentWorkspaceRepository(apiClient: client),
          ),
          child: StudentShell(location: state.uri.path, child: child),
        ),
        routes: [
          GoRoute(
            path: AppRoutes.studentDashboard,
            builder: (context, state) => const StudentDashboardScreen(),
          ),
          GoRoute(
            path: AppRoutes.studentModules,
            builder: (context, state) => const StudentModulesScreen(),
          ),
          GoRoute(
            path: AppRoutes.studentNotes,
            builder: (context, state) => const StudentNotesScreen(),
          ),
          GoRoute(
            path: AppRoutes.studentAverage,
            builder: (context, state) => const StudentAverageScreen(),
          ),
          GoRoute(
            path: AppRoutes.studentRanking,
            builder: (context, state) => const StudentRankingScreen(),
          ),
          GoRoute(
            path: AppRoutes.studentProfile,
            builder: (context, state) => const StudentProfileScreen(),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => ChangeNotifierProvider(
          create: (_) => ProfessorWorkspaceController(
            repository: ProfessorWorkspaceRepository(apiClient: client),
          ),
          child: ProfessorShell(location: state.uri.path, child: child),
        ),
        routes: [
          GoRoute(
            path: AppRoutes.professorDashboard,
            builder: (context, state) => const ProfessorDashboardScreen(),
          ),
          GoRoute(
            path: AppRoutes.professorModules,
            builder: (context, state) => const ProfessorModulesScreen(),
          ),
          GoRoute(
            path: AppRoutes.professorStudents,
            builder: (context, state) => const ProfessorStudentsScreen(),
          ),
          GoRoute(
            path: AppRoutes.professorNotes,
            builder: (context, state) => const ProfessorNotesScreen(),
          ),
          GoRoute(
            path: AppRoutes.professorProfile,
            builder: (context, state) => const ProfessorProfileScreen(),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AuthenticatedShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            builder: (context, state) {
              final user = authController.userSession;
              return ChangeNotifierProvider(
                create: (_) => DashboardController(
                  repository: DashboardRepository(apiClient: client),
                ),
                child: DashboardScreen(
                  adminName:
                      user?.nomComplet ?? user?.username ?? 'Administrateur',
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.students,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => StudentController(
                repository: StudentRepository(apiClient: client),
              ),
              child: const StudentsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.filieres,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => FiliereController(
                repository: FiliereRepository(apiClient: client),
              ),
              child: const FilieresScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.professors,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => ProfesseurController(
                repository: ProfesseurRepository(apiClient: client),
              ),
              child: const ProfesseursScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.modules,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => ModuleController(
                moduleRepository: ModuleRepository(apiClient: client),
                filiereRepository: FiliereRepository(apiClient: client),
                professeurRepository: ProfesseurRepository(apiClient: client),
              ),
              child: const ModulesScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.notes,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => NoteController(
                noteRepository: NoteRepository(apiClient: client),
                studentRepository: StudentRepository(apiClient: client),
                moduleRepository: ModuleRepository(apiClient: client),
              ),
              child: const NotesScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.admins,
            builder: (context, state) => ChangeNotifierProvider(
              create: (_) => AdminController(
                repository: AdminRepository(apiClient: client),
              ),
              child: const AdminsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
}
