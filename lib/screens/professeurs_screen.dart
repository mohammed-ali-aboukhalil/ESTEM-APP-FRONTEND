import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/network/api_exceptions.dart';
import '../core/widgets/api_error_view.dart';
import '../core/widgets/empty_state.dart';
import '../features/professeurs/models/professeur.dart';
import '../features/professeurs/presentation/professeur_controller.dart';
import '../features/professeurs/presentation/professeur_form_sheet.dart';

class ProfesseursScreen extends StatefulWidget {
  const ProfesseursScreen({super.key});

  @override
  State<ProfesseursScreen> createState() => _ProfesseursScreenState();
}

class _ProfesseursScreenState extends State<ProfesseursScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<ProfesseurController>().load());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfesseurController>(
      builder: (context, controller, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Professeurs'),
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
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Ajouter'),
        ),
        body: _body(controller),
      ),
    );
  }

  Widget _body(ProfesseurController controller) {
    if (controller.isLoading && controller.professeurs.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Chargement des professeurs',
        ),
      );
    }
    if (controller.errorMessage != null && controller.professeurs.isEmpty) {
      return ApiErrorView(
        message: controller.errorMessage!,
        onRetry: () => unawaited(controller.refresh()),
      );
    }

    final visibleProfesseurs = controller.filteredProfesseurs;
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        itemCount:
            1 + (visibleProfesseurs.isEmpty ? 1 : visibleProfesseurs.length),
        itemBuilder: (context, index) {
          if (index == 0) return _listHeader(controller);
          if (visibleProfesseurs.isEmpty) {
            return SizedBox(
              height: 190,
              child: EmptyState(
                message: controller.professeurs.isEmpty
                    ? 'Aucun professeur disponible.'
                    : 'Aucun professeur ne correspond à la recherche.',
                icon: Icons.school_outlined,
              ),
            );
          }
          return _professeurCard(
            context,
            controller,
            visibleProfesseurs[index - 1],
          );
        },
      ),
    );
  }

  Widget _listHeader(ProfesseurController controller) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: controller.setSearchQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Rechercher un professeur',
              hintText: 'Nom, prénom, username, email ou spécialité',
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
          if (controller.isLoading && controller.professeurs.isNotEmpty) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (controller.errorMessage != null &&
              controller.professeurs.isNotEmpty) ...[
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

  Widget _professeurCard(
    BuildContext context,
    ProfesseurController controller,
    Professeur professeur,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
          child: Text(
            professeur.prenom.isEmpty
                ? '?'
                : professeur.prenom[0].toUpperCase(),
          ),
        ),
        title: Text(
          professeur.fullName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                professeur.username,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                professeur.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (professeur.specialite?.isNotEmpty ?? false)
                Text(
                  'Spécialité : ${professeur.specialite}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        trailing: PopupMenuButton<_ProfesseurAction>(
          tooltip: 'Actions professeur',
          onSelected: (action) {
            switch (action) {
              case _ProfesseurAction.edit:
                _openForm(context, controller, professeur: professeur);
                break;
              case _ProfesseurAction.delete:
                _confirmDelete(context, controller, professeur);
                break;
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: _ProfesseurAction.edit,
              child: ListTile(
                leading: Icon(Icons.edit_outlined),
                title: Text('Modifier'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: _ProfesseurAction.delete,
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
    ProfesseurController controller, {
    Professeur? professeur,
  }) async {
    final savedProfesseur = await showProfesseurFormSheet(
      context,
      controller: controller,
      professeur: professeur,
    );
    if (!mounted || !context.mounted || savedProfesseur == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          professeur == null
              ? 'Professeur ajouté avec succès.'
              : 'Professeur modifié avec succès.',
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ProfesseurController controller,
    Professeur professeur,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer ce professeur ?'),
        content: Text(
          'Voulez-vous vraiment supprimer ${professeur.fullName} ?\n\n'
          'La suppression sera refusée si ce professeur est affecté à un ou '
          'plusieurs modules.',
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
      await controller.deleteProfesseur(professeur.idProfesseur);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Professeur supprimé avec succès.')),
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

enum _ProfesseurAction { edit, delete }
