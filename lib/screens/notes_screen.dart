import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/network/api_exceptions.dart';
import '../core/widgets/api_error_view.dart';
import '../core/widgets/empty_state.dart';
import '../features/notes/models/note_item.dart';
import '../features/notes/presentation/note_controller.dart';
import '../features/notes/presentation/note_form_sheet.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<NoteController>().load());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NoteController>(
      builder: (context, controller, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Gestion des notes'),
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
          onPressed: controller.students.isEmpty || controller.modules.isEmpty
              ? null
              : () => _openForm(context, controller),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter une note'),
        ),
        body: _body(controller),
      ),
    );
  }

  Widget _body(NoteController controller) {
    if (controller.isLoading && controller.notes.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Chargement des notes',
        ),
      );
    }
    if (controller.errorMessage != null && controller.notes.isEmpty) {
      return ApiErrorView(
        message: controller.errorMessage!,
        onRetry: () => unawaited(controller.refresh()),
      );
    }

    final visibleNotes = controller.filteredNotes;
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: 1 + (visibleNotes.isEmpty ? 1 : visibleNotes.length),
        itemBuilder: (context, index) {
          if (index == 0) return _listHeader(controller);
          if (visibleNotes.isEmpty) {
            return SizedBox(
              height: 190,
              child: EmptyState(
                message: controller.notes.isEmpty
                    ? 'Aucune note disponible.'
                    : 'Aucune note ne correspond aux filtres.',
                icon: Icons.grade_outlined,
              ),
            );
          }
          return _noteCard(context, controller, visibleNotes[index - 1]);
        },
      ),
    );
  }

  Widget _listHeader(NoteController controller) {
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
              labelText: 'Rechercher une note',
              hintText: 'Étudiant, module, note ou date',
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
          const SizedBox(height: 10),
          DropdownButtonFormField<int?>(
            initialValue: controller.selectedStudentId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Filtrer par étudiant',
              prefixIcon: Icon(Icons.person_outline),
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Tous les étudiants'),
              ),
              for (final student in controller.students)
                DropdownMenuItem<int?>(
                  value: student.idStudent,
                  child: Text(
                    '${student.fullName} • #${student.idStudent}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: controller.setStudentFilter,
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<int?>(
            initialValue: controller.selectedModuleId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Filtrer par module',
              prefixIcon: Icon(Icons.menu_book_outlined),
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Tous les modules'),
              ),
              for (final module in controller.modules)
                DropdownMenuItem<int?>(
                  value: module.idModule,
                  child: Text(
                    '${module.nomModule} • #${module.idModule}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: controller.setModuleFilter,
          ),
          if (controller.isLoading && controller.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (controller.errorMessage != null &&
              controller.notes.isNotEmpty) ...[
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
          if (controller.students.isEmpty || controller.modules.isEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'La création et la modification nécessitent des étudiants et '
              'des modules disponibles.',
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _noteCard(
    BuildContext context,
    NoteController controller,
    NoteItem note,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
          child: const Icon(Icons.grade_outlined),
        ),
        title: Text(
          note.nomCompletStudent,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                note.nomModule,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                'Note : ${_formatValue(note.valeur)} / 20 • '
                '${_formatDate(note.dateExamen)}',
              ),
              Text('Étudiant #${note.idStudent} • Module #${note.idModule}'),
            ],
          ),
        ),
        trailing: PopupMenuButton<_NoteAction>(
          tooltip: 'Actions note',
          onSelected: (action) {
            switch (action) {
              case _NoteAction.edit:
                _openForm(context, controller, note: note);
                break;
              case _NoteAction.delete:
                _confirmDelete(context, controller, note);
                break;
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: _NoteAction.edit,
              child: ListTile(
                leading: Icon(Icons.edit_outlined),
                title: Text('Modifier'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: _NoteAction.delete,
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
    NoteController controller, {
    NoteItem? note,
  }) async {
    final savedNote = await showNoteFormSheet(
      context,
      controller: controller,
      note: note,
      students: controller.students,
      modules: controller.modules,
    );
    if (!mounted || !context.mounted || savedNote == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          note == null
              ? 'Note ajoutée avec succès.'
              : 'Note modifiée avec succès.',
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    NoteController controller,
    NoteItem note,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette note ?'),
        content: Text(
          'Voulez-vous vraiment supprimer la note de '
          '${note.nomCompletStudent} pour ${note.nomModule} ?',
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
      await controller.deleteNote(note.idNote);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note supprimée avec succès.')),
        );
      }
    } on ApiException catch (error) {
      if (context.mounted) showApiException(context, error);
    }
  }
}

enum _NoteAction { edit, delete }

String _formatValue(double value) {
  final formatted = value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  return formatted.replaceFirst(RegExp(r'\.$'), '').replaceAll('.', ',');
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/'
    '${date.year.toString().padLeft(4, '0')}';
