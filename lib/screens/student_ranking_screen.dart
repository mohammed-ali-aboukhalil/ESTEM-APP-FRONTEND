import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/widgets/workspace_components.dart';
import '../core/widgets/empty_state.dart';
import '../features/student_space/presentation/student_workspace_controller.dart';
import '../features/student_space/presentation/student_workspace_widgets.dart';

class StudentRankingScreen extends StatefulWidget {
  const StudentRankingScreen({super.key});

  @override
  State<StudentRankingScreen> createState() => _StudentRankingScreenState();
}

class _StudentRankingScreenState extends State<StudentRankingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(context.read<StudentWorkspaceController>().loadRanking());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<StudentWorkspaceController>(
      builder: (context, controller, _) => RefreshIndicator(
        onRefresh: () => controller.loadRanking(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (controller.isLoadingRanking && !controller.hasLoadedRanking)
              const SizedBox(
                height: 240,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (controller.rankingError != null)
              WorkspaceInlineError(
                message: controller.rankingError!,
                onRetry: () => unawaited(controller.loadRanking(force: true)),
              )
            else if (controller.rankingUnavailable)
              const SizedBox(
                height: 220,
                child: EmptyState(
                  message:
                      'Votre classement n’est pas disponible pour le moment.',
                  icon: Icons.leaderboard_outlined,
                ),
              )
            else if (controller.ranking case final ranking?)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.leaderboard_outlined,
                        size: 44,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Votre rang dans la filière',
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '#${ranking.rang}',
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Moyenne : ${formatStudentNumber(ranking.moyenne)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text('Identifiant étudiant : ${ranking.idStudent}'),
                    ],
                  ),
                ),
              )
            else
              const SizedBox(
                height: 220,
                child: EmptyState(
                  message: 'Votre classement n’est pas disponible.',
                  icon: Icons.leaderboard_outlined,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
