import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../routes.dart';

class ProfessorShell extends StatelessWidget {
  const ProfessorShell({
    required this.location,
    required this.child,
    super.key,
  });

  final String location;
  final Widget child;

  int get _selectedIndex {
    if (location == AppRoutes.professorModules) return 1;
    if (location == AppRoutes.professorStudents) return 2;
    if (location == AppRoutes.professorNotes) return 3;
    return 0;
  }

  String get _title {
    if (location == AppRoutes.professorModules) return 'Mes modules';
    if (location == AppRoutes.professorStudents) return 'Mes étudiants';
    if (location == AppRoutes.professorNotes) return 'Mes notes';
    if (location == AppRoutes.professorProfile) return 'Mon profil';
    return 'Espace professeur';
  }

  @override
  Widget build(BuildContext context) {
    final isProfile = location == AppRoutes.professorProfile;
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        leading: isProfile
            ? IconButton(
                tooltip: 'Retour',
                onPressed: () => context.go(AppRoutes.professorDashboard),
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        actions: [
          if (!isProfile)
            IconButton(
              tooltip: 'Mon profil',
              onPressed: () => context.go(AppRoutes.professorProfile),
              icon: const Icon(Icons.account_circle_outlined),
            ),
          IconButton(
            tooltip: 'Déconnexion',
            onPressed: () async {
              await context.read<AuthController>().logout();
              if (context.mounted) context.go(AppRoutes.login);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          final route = switch (index) {
            0 => AppRoutes.professorDashboard,
            1 => AppRoutes.professorModules,
            2 => AppRoutes.professorStudents,
            _ => AppRoutes.professorNotes,
          };
          context.go(route);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Modules',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Étudiants',
          ),
          NavigationDestination(
            icon: Icon(Icons.grade_outlined),
            selectedIcon: Icon(Icons.grade),
            label: 'Notes',
          ),
        ],
      ),
    );
  }
}
