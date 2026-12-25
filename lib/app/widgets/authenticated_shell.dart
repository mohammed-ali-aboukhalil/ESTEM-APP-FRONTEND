import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../routes.dart';

class AuthenticatedShell extends StatelessWidget {
  const AuthenticatedShell({
    required this.location,
    required this.child,
    super.key,
  });

  final String location;
  final Widget child;

  int get _selectedIndex {
    if (location == AppRoutes.dashboard) return 0;
    if (location == AppRoutes.students) return 1;
    return 2;
  }

  void _showMoreMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            _MoreMenuItem(
              icon: Icons.account_tree_outlined,
              label: 'Filières et classements',
              onTap: () =>
                  _openRoute(context, sheetContext, AppRoutes.filieres),
            ),
            _MoreMenuItem(
              icon: Icons.person_outline,
              label: 'Professeurs',
              onTap: () =>
                  _openRoute(context, sheetContext, AppRoutes.professors),
            ),
            _MoreMenuItem(
              icon: Icons.menu_book_outlined,
              label: 'Modules',
              onTap: () => _openRoute(context, sheetContext, AppRoutes.modules),
            ),
            _MoreMenuItem(
              icon: Icons.grade_outlined,
              label: 'Notes',
              onTap: () => _openRoute(context, sheetContext, AppRoutes.notes),
            ),
            _MoreMenuItem(
              icon: Icons.admin_panel_settings_outlined,
              label: 'Administrateurs',
              onTap: () => _openRoute(context, sheetContext, AppRoutes.admins),
            ),
            const Divider(height: 1),
            _MoreMenuItem(
              icon: Icons.logout,
              label: 'Déconnexion',
              onTap: () async {
                Navigator.pop(sheetContext);
                await context.read<AuthController>().logout();
                if (!context.mounted) return;
                context.go(AppRoutes.login);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openRoute(
    BuildContext context,
    BuildContext sheetContext,
    String route,
  ) {
    Navigator.pop(sheetContext);
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          if (index == 0) {
            context.go(AppRoutes.dashboard);
          } else if (index == 1) {
            context.go(AppRoutes.students);
          } else {
            _showMoreMenu(context);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Étudiants',
          ),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Plus'),
        ],
      ),
    );
  }
}

class _MoreMenuItem extends StatelessWidget {
  const _MoreMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(leading: Icon(icon), title: Text(label), onTap: onTap);
  }
}
