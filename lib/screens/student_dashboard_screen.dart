import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../app/routes.dart';
import '../app/widgets/workspace_components.dart';
import '../core/widgets/empty_state.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/student_space/presentation/student_workspace_controller.dart';
import '../features/student_space/presentation/student_workspace_widgets.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(context.read<StudentWorkspaceController>().loadAll());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().userSession;
    return Consumer<StudentWorkspaceController>(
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
                            'Bienvenue, ${user?.nomComplet ?? 'Étudiant'}',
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
                            user?.username ?? '',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onPrimary
                                  .withValues(alpha: 0.85),
                            ),
                          ),
                          if (user?.filiere != null)
                            Text(
                              user!.filiere!.nomFiliere,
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
              'Ma situation scolaire',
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
                  label: 'Modules',
                  value: _count(
                    controller.isLoadingModules,
                    controller.hasLoadedModules,
                    controller.modulesError,
                    controller.modules.length,
                  ),
                  icon: Icons.menu_book_outlined,
                ),
                WorkspaceMetricCard(
                  label: 'Notes',
                  value: _count(
                    controller.isLoadingNotes,
                    controller.hasLoadedNotes,
                    controller.notesError,
                    controller.notes.length,
                  ),
                  icon: Icons.grade_outlined,
                ),
                WorkspaceMetricCard(
                  label: 'Moyenne générale',
                  value:
                      controller.isLoadingAverage ||
                          !controller.hasLoadedAverage
                      ? '…'
                      : controller.averageError != null
                      ? '—'
                      : formatStudentNumber(controller.average!.moyenne),
                  icon: Icons.calculate_outlined,
                ),
                WorkspaceMetricCard(
                  label: 'Statut',
                  value:
                      controller.isLoadingAverage ||
                          !controller.hasLoadedAverage
                      ? '…'
                      : controller.averageError != null
                      ? '—'
                      : controller.average!.statut,
                  icon: Icons.verified_outlined,
                ),
                WorkspaceMetricCard(
                  label: 'Mon rang',
                  value:
                      controller.isLoadingRanking ||
                          !controller.hasLoadedRanking
                      ? '…'
                      : controller.rankingError != null ||
                            controller.rankingUnavailable
                      ? '—'
                      : '${controller.ranking!.rang}',
                  icon: Icons.leaderboard_outlined,
                ),
              ],
            ),
            for (final entry in [
              (controller.modulesError, controller.loadModules),
              (controller.notesError, controller.loadNotes),
              (controller.averageError, controller.loadAverage),
              (controller.rankingError, controller.loadRanking),
            ])
              if (entry.$1 != null) ...[
                const SizedBox(height: 8),
                WorkspaceInlineError(
                  message: entry.$1!,
                  onRetry: () => unawaited(entry.$2(force: true)),
                ),
              ],
            const SizedBox(height: 20),
            Text('Accès rapide', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            _QuickLink(
              icon: Icons.menu_book_outlined,
              label: 'Mes modules',
              onTap: () => context.go(AppRoutes.studentModules),
            ),
            _QuickLink(
              icon: Icons.grade_outlined,
              label: 'Mes notes',
              onTap: () => context.go(AppRoutes.studentNotes),
            ),
            _QuickLink(
              icon: Icons.calculate_outlined,
              label: 'Ma moyenne',
              onTap: () => context.go(AppRoutes.studentAverage),
            ),
            _QuickLink(
              icon: Icons.leaderboard_outlined,
              label: 'Mon classement',
              onTap: () => context.go(AppRoutes.studentRanking),
            ),
            _QuickLink(
              icon: Icons.person_outline,
              label: 'Mon profil',
              onTap: () => context.go(AppRoutes.studentProfile),
            ),
            if (controller.hasLoadedModules &&
                controller.hasLoadedNotes &&
                controller.modulesError == null &&
                controller.notesError == null &&
                controller.modules.isEmpty &&
                controller.notes.isEmpty) ...[
              const SizedBox(height: 10),
              const EmptyState(
                message: 'Aucune activité scolaire n’est disponible.',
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
