import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/network/api_exceptions.dart';
import '../core/widgets/api_error_view.dart';
import '../core/widgets/empty_state.dart';
import '../features/modules/models/module_item.dart';
import '../features/modules/presentation/module_controller.dart';
import '../features/modules/presentation/module_form_sheet.dart';

class ModulesScreen extends StatefulWidget {
  const ModulesScreen({super.key});

  @override
  State<ModulesScreen> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends State<ModulesScreen> {
  static final _coefficientFormat = NumberFormat('0.##', 'fr_FR');
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<ModuleController>().load());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ModuleController>(
      builder: (context, controller, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Modules'),
          actions: [
            IconButton(
              onPressed: controller.isLoading
                  ? null
                  : () => unawaited(controller.refresh()),
              tooltip: 'Actualiser',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed:
              controller.filieres.isEmpty || controller.professeurs.isEmpty
              ? null
              : () => _openForm(context, controller),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter'),
        ),
        body: _body(controller),
      ),
    );
  }

  Widget _body(ModuleController controller) {
    if (controller.isLoading && controller.modules.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Chargement des modules',
        ),
      );
    }
    if (controller.errorMessage != null && controller.modules.isEmpty) {
      return ApiErrorView(
        message: controller.errorMessage!,
        onRetry: () => unawaited(controller.refresh()),
      );
    }

    final visibleModules = controller.filteredModules;
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: 1 + (visibleModules.isEmpty ? 1 : visibleModules.length),
        itemBuilder: (context, index) {
          if (index == 0) return _listHeader(controller);
          if (visibleModules.isEmpty) {
            return SizedBox(
              height: 190,
              child: EmptyState(
                message: controller.modules.isEmpty
                    ? 'Aucun module disponible.'
                    : 'Aucun module ne correspond à la recherche.',
                icon: Icons.menu_book_outlined,
              ),
            );
          }
          return _moduleCard(context, controller, visibleModules[index - 1]);
        },
      ),
    );
  }

  Widget _listHeader(ModuleController controller) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: controller.setSearchQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Rechercher un module',
              hintText: 'Nom, filière, professeur ou coefficient',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        controller.setSearchQuery('');
                      },
                      tooltip: 'Effacer la recherche',
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          if (controller.filieres.isEmpty ||
              controller.professeurs.isEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'La création et la modification nécessitent au moins une filière '
              'et un professeur disponibles.',
            ),
          ],
          if (controller.isLoading && controller.modules.isNotEmpty) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (controller.errorMessage != null &&
              controller.modules.isNotEmpty) ...[
            const SizedBox(height: 8),
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(child: Text(controller.errorMessage!)),
                    TextButton(
                      onPressed: () => unawaited(controller.refresh()),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _moduleCard(
    BuildContext context,
    ModuleController controller,
    ModuleItem module,
  ) {
    final filiere = controller.filiereFor(module);
    final professeur = controller.professeurFor(module);
    final filiereLabel = filiere == null
        ? module.nomFiliere ?? 'ID ${module.idFiliere ?? '—'}'
        : '${filiere.codeFiliere} — ${filiere.nomFiliere}';
    final professeurLabel =
        professeur?.fullName ??
        module.nomProfesseur ??
        'ID ${module.idProfesseur ?? '—'}';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
          child: const Icon(Icons.menu_book_outlined),
        ),
        title: Text(
          module.nomModule,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ID ${module.idModule} • Coefficient ${_coefficientFormat.format(module.coefficient)}',
              ),
              Text(
                'Filière : $filiereLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                'Professeur : $professeurLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        trailing: PopupMenuButton<_ModuleAction>(
          tooltip: 'Actions module',
          onSelected: (action) {
            switch (action) {
              case _ModuleAction.edit:
                _openForm(context, controller, module: module);
                break;
              case _ModuleAction.delete:
                _confirmDelete(context, controller, module);
                break;
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: _ModuleAction.edit,
              child: ListTile(
                leading: Icon(Icons.edit_outlined),
                title: Text('Modifier'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: _ModuleAction.delete,
              child: ListTile(
                leading: Icon(Icons.delete_outline),
                title: Text('Supprimer'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openForm(
    BuildContext context,
    ModuleController controller, {
    ModuleItem? module,
  }) async {
    final savedModule = await showModuleFormSheet(
      context,
      controller: controller,
      module: module,
      filieres: controller.filieres,
      professeurs: controller.professeurs,
    );
    if (!mounted || !context.mounted || savedModule == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          module == null
              ? 'Module ajouté avec succès.'
              : 'Module modifié avec succès.',
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ModuleController controller,
    ModuleItem module,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer ce module ?'),
        content: Text(
          'Voulez-vous vraiment supprimer « ${module.nomModule} » ?\n\n'
          'Le serveur peut refuser la suppression si des notes sont associées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await controller.deleteModule(module.idModule);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Module supprimé avec succès.')),
        );
      }
    } on ApiConflictException catch (error) {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Suppression impossible'),
          content: Text(error.message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } on ApiException catch (error) {
      if (context.mounted) showApiException(context, error);
    }
  }
}

enum _ModuleAction { edit, delete }
