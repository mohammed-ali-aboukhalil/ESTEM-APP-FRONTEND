import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/network/api_exceptions.dart';
import '../core/widgets/api_error_view.dart';
import '../core/widgets/empty_state.dart';
import '../features/filieres/presentation/filiere_controller.dart';
import '../features/filieres/presentation/filiere_details_sheet.dart';
import '../features/filieres/presentation/filiere_form_sheet.dart';
import '../features/students/models/filiere.dart';

class FilieresScreen extends StatefulWidget {
  const FilieresScreen({super.key});

  @override
  State<FilieresScreen> createState() => _FilieresScreenState();
}

class _FilieresScreenState extends State<FilieresScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<FiliereController>().load());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FiliereController>(
      builder: (context, controller, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Filières'),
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
          onPressed: () => _openForm(context, controller),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter'),
        ),
        body: _body(controller),
      ),
    );
  }

  Widget _body(FiliereController controller) {
    if (controller.isLoading && controller.filieres.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Chargement des filières',
        ),
      );
    }
    if (controller.errorMessage != null && controller.filieres.isEmpty) {
      return ApiErrorView(
        message: controller.errorMessage!,
        onRetry: () => unawaited(controller.refresh()),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 96),
        children: [
          if (controller.isLoading && controller.filieres.isNotEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: LinearProgressIndicator(),
            ),
          if (controller.errorMessage != null && controller.filieres.isNotEmpty)
            _refreshError(controller),
          if (controller.filieres.isEmpty)
            const SizedBox(
              height: 240,
              child: EmptyState(
                message: 'Aucune filière disponible.',
                icon: Icons.account_tree_outlined,
              ),
            )
          else
            for (final filiere in controller.filieres)
              _filiereCard(context, controller, filiere),
        ],
      ),
    );
  }

  Widget _refreshError(FiliereController controller) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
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
    );
  }

  Widget _filiereCard(
    BuildContext context,
    FiliereController controller,
    Filiere filiere,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: () => _openDetails(context, controller, filiere),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
          child: const Icon(Icons.account_tree_outlined),
        ),
        title: Text(
          filiere.codeFiliere,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'ID ${filiere.idFiliere} • ${filiere.nomFiliere}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Voir le classement',
              onPressed: () => _openDetails(context, controller, filiere),
              icon: const Icon(Icons.leaderboard_outlined),
            ),
            PopupMenuButton<_FiliereAction>(
              tooltip: 'Actions filière',
              onSelected: (action) {
                switch (action) {
                  case _FiliereAction.edit:
                    _openForm(context, controller, filiere: filiere);
                    break;
                  case _FiliereAction.delete:
                    _confirmDelete(context, controller, filiere);
                    break;
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: _FiliereAction.edit,
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Modifier'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: _FiliereAction.delete,
                  child: ListTile(
                    leading: Icon(Icons.delete_outline),
                    title: Text('Supprimer'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openForm(
    BuildContext context,
    FiliereController controller, {
    Filiere? filiere,
  }) async {
    final savedFiliere = await showFiliereFormSheet(
      context,
      controller: controller,
      filiere: filiere,
      existingFilieres: controller.filieres,
    );
    if (!mounted || !context.mounted || savedFiliere == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          filiere == null
              ? 'Filière ajoutée avec succès.'
              : 'Filière modifiée avec succès.',
        ),
      ),
    );
  }

  Future<void> _openDetails(
    BuildContext context,
    FiliereController controller,
    Filiere filiere,
  ) {
    return showFiliereDetailsSheet(
      context,
      filiere: filiere,
      controller: controller,
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    FiliereController controller,
    Filiere filiere,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette filière ?'),
        content: Text(
          'Voulez-vous vraiment supprimer ${filiere.codeFiliere} — '
          '${filiere.nomFiliere} ?\n\n'
          'Le serveur refusera la suppression si des étudiants ou des modules '
          'sont encore associés.',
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
      await controller.deleteFiliere(filiere.idFiliere);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Filière supprimée avec succès.')),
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

enum _FiliereAction { edit, delete }
