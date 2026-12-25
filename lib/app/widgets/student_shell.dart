import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../routes.dart';

class StudentShell extends StatelessWidget {
  const StudentShell({required this.location, required this.child, super.key});

  final String location;
  final Widget child;

  int get _selectedIndex => switch (location) {
    AppRoutes.studentModules => 1,
    AppRoutes.studentNotes => 2,
    AppRoutes.studentAverage => 3,
    AppRoutes.studentRanking => 4,
    _ => 0,
  };

  String get _title => switch (location) {
    AppRoutes.studentModules => 'Mes modules',
    AppRoutes.studentNotes => 'Mes notes',
    AppRoutes.studentAverage => 'Ma moyenne',
    AppRoutes.studentRanking => 'Mon classement',
    AppRoutes.studentProfile => 'Mon profil',
    _ => 'Espace étudiant',
  };

  @override
  Widget build(BuildContext context) {
    final isProfile = location == AppRoutes.studentProfile;
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        leading: isProfile
            ? IconButton(
                tooltip: 'Retour',
                onPressed: () => context.go(AppRoutes.studentDashboard),
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        actions: [
          if (!isProfile)
            IconButton(
              tooltip: 'Mon profil',
              onPressed: () => context.go(AppRoutes.studentProfile),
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
            0 => AppRoutes.studentDashboard,
            1 => AppRoutes.studentModules,
            2 => AppRoutes.studentNotes,
            3 => AppRoutes.studentAverage,
            _ => AppRoutes.studentRanking,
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
            icon: Icon(Icons.grade_outlined),
            selectedIcon: Icon(Icons.grade),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: 'Moyenne',
          ),
          NavigationDestination(
            icon: Icon(Icons.leaderboard_outlined),
            selectedIcon: Icon(Icons.leaderboard),
            label: 'Rang',
          ),
        ],
      ),
    );
  }
}
