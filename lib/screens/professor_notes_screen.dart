import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/network/api_exceptions.dart';
import '../core/widgets/empty_state.dart';
import '../core/widgets/api_error_view.dart';
import '../features/notes/models/note_item.dart';
import '../features/professor_space/presentation/professor_note_form_sheet.dart';
import '../features/professor_space/presentation/professor_workspace_controller.dart';

class ProfessorNotesScreen extends StatefulWidget {
  const ProfessorNotesScreen({super.key});

  @override
  State<ProfessorNotesScreen> createState() => _ProfessorNotesScreenState();
}

class _ProfessorNotesScreenState extends State<ProfessorNotesScreen> {
  final _searchController = TextEditingController();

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
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfessorWorkspaceController>(
      builder: (context, controller, _) => Stack(
        children: [
          _body(controller),
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              onPressed: _canAddNote(controller)
                  ? () => _openForm(context, controller)
                  : null,
              icon: const Icon(Icons.add),
              label: const Text('Ajouter une note'),
            ),
          ),
        ],
      ),
    );
  }

  bool _canAddNote(ProfessorWorkspaceController controller) =>
      controller.hasLoadedStudents &&
      controller.hasLoadedModules &&
      !controller.isLoadingStudents &&
      !controller.isLoadingModules &&
      controller.studentsError == null &&
      controller.modulesError == null &&
      controller.students.isNotEmpty &&
      controller.modules.isNotEmpty;

  Widget _body(ProfessorWorkspaceController controller) {
    if (controller.isLoadingNotes && !controller.hasLoadedNotes) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Chargement des notes',
        ),
      );
    }
    if (controller.notesError != null && controller.notes.isEmpty) {
      return ApiErrorView(
        message: controller.notesError!,
        onRetry: () => unawaited(controller.loadNotes(force: true)),
      );
    }

    final visibleNotes = controller.filteredNotes;
    return RefreshIndicator(
      onRefresh: controller.refreshAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: controller.setNoteSearchQuery,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: 'Rechercher une note',
                    hintText: 'Étudiant, module, valeur ou date',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Effacer la recherche',
                            onPressed: () {
                              _searchController.clear();
                              controller.setNoteSearchQuery('');
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Actualiser les notes',
                onPressed: controller.isLoadingNotes
                    ? null
                    : () => unawaited(controller.refreshAll()),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          if (controller.modules.isNotEmpty) ...[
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
                  child: Text('Tous mes modules'),
                ),
                for (final module in controller.modules)
                  DropdownMenuItem<int?>(
                    value: module.idModule,
                    child: Text(
                      module.nomModule,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: controller.setModuleFilter,
            ),
          ],
          if (controller.isLoadingNotes && controller.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (controller.notesError != null && controller.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(child: Text(controller.notesError!)),
                    TextButton(
                      onPressed: () =>
                          unawaited(controller.loadNotes(force: true)),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (controller.modulesError != null ||
              controller.studentsError != null) ...[
            const SizedBox(height: 8),
            Text(
              'Les listes personnelles requises pour ajouter ou modifier '
              'une note ne sont pas toutes disponibles.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 8),
          if (visibleNotes.isEmpty)
            SizedBox(
              height: 190,
              child: EmptyState(
                message: controller.notes.isEmpty
                    ? 'Aucune note disponible pour vos modules.'
                    : 'Aucune note ne correspond aux critères.',
                icon: Icons.grade_outlined,
              ),
            )
          else
            for (final note in visibleNotes)
              _NoteCard(
                note: note,
                canEdit: _canEditNote(note, controller),
                onEdit: () => _openForm(context, controller, note: note),
                onDelete: () => _confirmDelete(context, controller, note),
              ),
        ],
      ),
    );
  }

  bool _canEditNote(NoteItem note, ProfessorWorkspaceController controller) =>
      controller.students.any(
        (student) => student.idStudent == note.idStudent,
      ) &&
      controller.modules.any((module) => module.idModule == note.idModule);

  Future<void> _openForm(
    BuildContext context,
    ProfessorWorkspaceController controller, {
    NoteItem? note,
  }) async {
    final savedNote = await showProfessorNoteFormSheet(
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
    ProfessorWorkspaceController controller,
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
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  final NoteItem note;
  final bool canEdit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final value = note.valeur
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '')
        .replaceAll('.', ',');
    final date =
        '${note.dateExamen.day.toString().padLeft(2, '0')}/'
        '${note.dateExamen.month.toString().padLeft(2, '0')}/'
        '${note.dateExamen.year.toString().padLeft(4, '0')}';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: const Icon(Icons.grade_outlined),
        ),
        title: Text(
          note.nomCompletStudent,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${note.nomModule}\n'
          'Note : $value / 20 • $date',
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<_NoteAction>(
          tooltip: 'Actions sur la note',
          onSelected: (action) {
            if (action == _NoteAction.edit) onEdit();
            if (action == _NoteAction.delete) onDelete();
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: _NoteAction.edit,
              enabled: canEdit,
              child: const Text('Modifier'),
            ),
            const PopupMenuItem(
              value: _NoteAction.delete,
              child: Text('Supprimer'),
            ),
          ],
        ),
      ),
    );
  }
}

enum _NoteAction { edit, delete }
