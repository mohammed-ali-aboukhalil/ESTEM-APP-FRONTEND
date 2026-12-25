import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/widgets/workspace_components.dart';
import '../core/widgets/empty_state.dart';
import '../features/notes/models/note_item.dart';
import '../features/student_space/presentation/student_workspace_controller.dart';
import '../features/student_space/presentation/student_workspace_widgets.dart';

class StudentNotesScreen extends StatefulWidget {
  const StudentNotesScreen({super.key});

  @override
  State<StudentNotesScreen> createState() => _StudentNotesScreenState();
}

class _StudentNotesScreenState extends State<StudentNotesScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(context.read<StudentWorkspaceController>().loadNotes());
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
    return Consumer<StudentWorkspaceController>(
      builder: (context, controller, _) => RefreshIndicator(
        onRefresh: () => controller.loadNotes(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _searchController,
              onChanged: controller.setNoteSearchQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Rechercher une note',
                hintText: 'Nom du module',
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
            if (controller.noteModuleOptions.length > 1 ||
                controller.selectedModuleId != null) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                key: ValueKey(controller.selectedModuleId),
                initialValue: controller.selectedModuleId,
                decoration: const InputDecoration(
                  labelText: 'Filtrer par module',
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Tous les modules'),
                  ),
                  for (final module in controller.noteModuleOptions)
                    DropdownMenuItem<int?>(
                      value: module.id,
                      child: Text(module.name),
                    ),
                ],
                onChanged: controller.setModuleFilter,
              ),
            ],
            const SizedBox(height: 12),
            if (controller.isLoadingNotes && !controller.hasLoadedNotes)
              const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              if (controller.isLoadingNotes) const LinearProgressIndicator(),
              if (controller.notesError != null) ...[
                const SizedBox(height: 8),
                WorkspaceInlineError(
                  message: controller.notesError!,
                  onRetry: () => unawaited(controller.loadNotes(force: true)),
                ),
              ],
              const SizedBox(height: 8),
              if (controller.notesError == null && controller.notes.isEmpty)
                const SizedBox(
                  height: 200,
                  child: EmptyState(
                    message: 'Aucune note n’est disponible pour le moment.',
                    icon: Icons.grade_outlined,
                  ),
                )
              else if (controller.notesError == null &&
                  controller.filteredNotes.isEmpty)
                const SizedBox(
                  height: 200,
                  child: EmptyState(
                    message: 'Aucune note ne correspond à vos filtres.',
                    icon: Icons.search_off_outlined,
                  ),
                )
              else
                for (final note in controller.filteredNotes)
                  _NoteCard(note: note),
            ],
          ],
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note});

  final NoteItem note;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: const Icon(Icons.grade_outlined),
        ),
        title: Text(
          note.nomModule,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text('Examen : ${formatStudentDate(note.dateExamen)}'),
        trailing: Text(
          formatStudentNumber(note.valeur),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
