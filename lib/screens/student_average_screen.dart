import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/widgets/workspace_components.dart';
import '../core/widgets/empty_state.dart';
import '../features/student_space/presentation/student_workspace_controller.dart';
import '../features/student_space/presentation/student_workspace_widgets.dart';

class StudentAverageScreen extends StatefulWidget {
  const StudentAverageScreen({super.key});

  @override
  State<StudentAverageScreen> createState() => _StudentAverageScreenState();
}

class _StudentAverageScreenState extends State<StudentAverageScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(context.read<StudentWorkspaceController>().loadAverage());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<StudentWorkspaceController>(
      builder: (context, controller, _) => RefreshIndicator(
        onRefresh: () => controller.loadAverage(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (controller.isLoadingAverage && !controller.hasLoadedAverage)
              const SizedBox(
                height: 240,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (controller.averageError != null)
              WorkspaceInlineError(
                message: controller.averageError!,
                onRetry: () => unawaited(controller.loadAverage(force: true)),
              )
            else if (controller.average case final average?)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.calculate_outlined,
                        size: 44,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Votre moyenne générale',
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        formatStudentNumber(average.moyenne),
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Chip(
                        avatar: const Icon(Icons.check_circle_outline),
                        label: Text(average.statut),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        average.nomComplet,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              )
            else
              const SizedBox(
                height: 220,
                child: EmptyState(
                  message: 'Votre moyenne n’est pas disponible pour le moment.',
                  icon: Icons.calculate_outlined,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
