import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/network/api_exceptions.dart';
import '../core/widgets/api_error_view.dart';
import '../core/widgets/empty_state.dart';
import '../features/admins/models/admin_account.dart';
import '../features/admins/presentation/admin_controller.dart';
import '../features/admins/presentation/admin_form_sheet.dart';

class AdminsScreen extends StatefulWidget {
  const AdminsScreen({super.key});

  @override
  State<AdminsScreen> createState() => _AdminsScreenState();
}

class _AdminsScreenState extends State<AdminsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<AdminController>().load());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AdminController>(
      builder: (context, controller, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Administrateurs'),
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

  Widget _body(AdminController controller) {
    if (controller.isLoading && controller.admins.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Chargement des administrateurs',
        ),
      );
    }
    if (controller.errorMessage != null && controller.admins.isEmpty) {
      return ApiErrorView(
        message: controller.errorMessage!,
        onRetry: () => unawaited(controller.refresh()),
      );
    }

    final visibleAdmins = controller.filteredAdmins;
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: 1 + (visibleAdmins.isEmpty ? 1 : visibleAdmins.length),
        itemBuilder: (context, index) {
          if (index == 0) return _listHeader(controller);
          if (visibleAdmins.isEmpty) {
            return SizedBox(
              height: 190,
              child: EmptyState(
                message: controller.admins.isEmpty
                    ? 'Aucun administrateur disponible.'
                    : 'Aucun administrateur ne correspond à la recherche.',
                icon: Icons.admin_panel_settings_outlined,
              ),
            );
          }
          return _adminCard(context, controller, visibleAdmins[index - 1]);
        },
      ),
    );
  }

  Widget _listHeader(AdminController controller) {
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
              labelText: 'Rechercher un administrateur',
              hintText: 'Nom, identifiant, email ou rôle',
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
          if (controller.isLoading && controller.admins.isNotEmpty) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (controller.errorMessage != null &&
              controller.admins.isNotEmpty) ...[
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

  Widget _adminCard(
    BuildContext context,
    AdminController controller,
    AdminAccount admin,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
          child: const Icon(Icons.admin_panel_settings_outlined),
        ),
        title: Text(
          admin.fullName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ID ${admin.idAdmin} • ${admin.username}'),
              Text(admin.email, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (admin.role != null) Text('Rôle : ${admin.role}'),
            ],
          ),
        ),
        trailing: PopupMenuButton<_AdminAction>(
          tooltip: 'Actions administrateur',
          onSelected: (action) {
            switch (action) {
              case _AdminAction.edit:
                _openForm(context, controller, admin: admin);
                break;
              case _AdminAction.delete:
                _confirmDelete(context, controller, admin);
                break;
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: _AdminAction.edit,
              child: ListTile(
                leading: Icon(Icons.edit_outlined),
                title: Text('Modifier'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: _AdminAction.delete,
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
    AdminController controller, {
    AdminAccount? admin,
  }) async {
    final savedAdmin = await showAdminFormSheet(
      context,
      controller: controller,
      admin: admin,
    );
    if (!mounted || !context.mounted || savedAdmin == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          admin == null
              ? 'Administrateur créé avec succès.'
              : 'Administrateur modifié avec succès.',
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AdminController controller,
    AdminAccount admin,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cet administrateur ?'),
        content: Text(
          'Voulez-vous vraiment supprimer le compte de ${admin.fullName} ? '
          'Le serveur empêchera la suppression du dernier administrateur.',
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
      await controller.deleteAdmin(admin.idAdmin);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Administrateur supprimé.')),
        );
      }
    } on ApiException catch (error) {
      if (context.mounted) showApiException(context, error);
    }
  }
}

enum _AdminAction { edit, delete }
