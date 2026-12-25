import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/widgets/empty_state.dart';
import '../app/widgets/workspace_components.dart';
import '../features/modules/models/module_item.dart';
import '../features/professor_space/presentation/professor_workspace_controller.dart';

class ProfessorModulesScreen extends StatefulWidget {
  const ProfessorModulesScreen({super.key});

  @override
  State<ProfessorModulesScreen> createState() => _ProfessorModulesScreenState();
}

class _ProfessorModulesScreenState extends State<ProfessorModulesScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(context.read<ProfessorWorkspaceController>().loadModules());
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfessorWorkspaceController>(
      builder: (context, controller, _) => RefreshIndicator(
        onRefresh: () => controller.loadModules(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: controller.setModuleSearchQuery,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'Rechercher un module',
                      hintText: 'Nom, filière ou professeur',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Effacer la recherche',
                              onPressed: () {
                                _searchController.clear();
                                controller.setModuleSearchQuery('');
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Actualiser les modules',
                  onPressed: controller.isLoadingModules
                      ? null
                      : () => unawaited(controller.loadModules(force: true)),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (controller.isLoadingModules && !controller.hasLoadedModules)
              const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              if (controller.isLoadingModules) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(),
              ],
              if (controller.modulesError != null) ...[
                const SizedBox(height: 8),
                WorkspaceInlineError(
                  message: controller.modulesError!,
                  onRetry: () => unawaited(controller.loadModules(force: true)),
                ),
              ],
              const SizedBox(height: 8),
              if (controller.modulesError == null && controller.modules.isEmpty)
                const SizedBox(
                  height: 200,
                  child: EmptyState(
                    message: 'Aucun module ne vous est actuellement attribué.',
                    icon: Icons.menu_book_outlined,
                  ),
                )
              else if (controller.modulesError == null &&
                  controller.filteredModules.isEmpty)
                const SizedBox(
                  height: 200,
                  child: EmptyState(
                    message: 'Aucun module ne correspond à la recherche.',
                    icon: Icons.search_off_outlined,
                  ),
                )
              else
                for (final module in controller.filteredModules)
                  _ModuleCard(module: module),
            ],
          ],
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.module});

  final ModuleItem module;

  @override
  Widget build(BuildContext context) {
    final coefficient = module.coefficient
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '')
        .replaceAll('.', ',');
    final filiere = module.nomFiliere ?? 'Non renseignée';
    final professeur =
        module.nomProfesseur ??
        (module.idProfesseur == null ? null : 'ID ${module.idProfesseur}');

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: const Icon(Icons.menu_book_outlined),
        ),
        title: Text(
          module.nomModule,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Coefficient : $coefficient'),
              Text('Filière : $filiere'),
              if (professeur != null) Text('Professeur : $professeur'),
            ],
          ),
        ),
      ),
    );
  }
}
