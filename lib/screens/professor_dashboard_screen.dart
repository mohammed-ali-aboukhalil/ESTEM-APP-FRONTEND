import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../app/routes.dart';
import '../app/widgets/workspace_components.dart';
import '../core/widgets/empty_state.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/professor_space/presentation/professor_workspace_controller.dart';

class ProfessorDashboardScreen extends StatefulWidget {
  const ProfessorDashboardScreen({super.key});

  @override
  State<ProfessorDashboardScreen> createState() =>
      _ProfessorDashboardScreenState();
}

class _ProfessorDashboardScreenState extends State<ProfessorDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(context.read<ProfessorWorkspaceController>().loadAll());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().userSession;
    return Consumer<ProfessorWorkspaceController>(
      builder: (context, controller, _) => RefreshIndicator(
        onRefresh: controller.refreshAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Theme.of(context).colorScheme.primary,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const CircleAvatar(child: Icon(Icons.waving_hand_outlined)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bienvenue, ${user?.nomComplet ?? 'Professeur'}',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Votre espace pédagogique',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onPrimary
                                  .withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Votre activité',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.35,
              children: [
                WorkspaceMetricCard(
                  label: 'Modules enseignés',
                  value: _count(
                    controller.isLoadingModules,
                    controller.hasLoadedModules,
                    controller.modulesError,
                    controller.modules.length,
                  ),
                  icon: Icons.menu_book_outlined,
                ),
                WorkspaceMetricCard(
                  label: 'Étudiants accessibles',
                  value: _count(
                    controller.isLoadingStudents,
                    controller.hasLoadedStudents,
                    controller.studentsError,
                    controller.students.length,
                  ),
                  icon: Icons.school_outlined,
                ),
                WorkspaceMetricCard(
                  label: 'Notes consultables',
                  value: _count(
                    controller.isLoadingNotes,
                    controller.hasLoadedNotes,
                    controller.notesError,
                    controller.notes.length,
                  ),
                  icon: Icons.grade_outlined,
                ),
              ],
            ),
            for (final error in [
              controller.modulesError,
              controller.studentsError,
              controller.notesError,
            ])
              if (error != null) ...[
                const SizedBox(height: 8),
                WorkspaceInlineError(
                  message: error,
                  onRetry: () => unawaited(controller.refreshAll()),
                ),
              ],
            const SizedBox(height: 20),
            Text('Accès rapide', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            _QuickLink(
              icon: Icons.menu_book_outlined,
              label: 'Mes modules',
              onTap: () => context.go(AppRoutes.professorModules),
            ),
            _QuickLink(
              icon: Icons.school_outlined,
              label: 'Mes étudiants',
              onTap: () => context.go(AppRoutes.professorStudents),
            ),
            _QuickLink(
              icon: Icons.grade_outlined,
              label: 'Mes notes',
              onTap: () => context.go(AppRoutes.professorNotes),
            ),
            _QuickLink(
              icon: Icons.person_outline,
              label: 'Mon profil',
              onTap: () => context.go(AppRoutes.professorProfile),
            ),
            if (!controller.isLoadingModules &&
                !controller.isLoadingStudents &&
                !controller.isLoadingNotes &&
                controller.modulesError == null &&
                controller.studentsError == null &&
                controller.notesError == null &&
                controller.modules.isEmpty &&
                controller.students.isEmpty &&
                controller.notes.isEmpty) ...[
              const SizedBox(height: 10),
              const EmptyState(
                message: 'Aucune activité pédagogique disponible.',
                icon: Icons.school_outlined,
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _count(bool isLoading, bool hasLoaded, String? error, int count) {
    if (isLoading || !hasLoaded) return '…';
    if (error != null) return '—';
    return '$count';
  }
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
