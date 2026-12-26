import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/widgets/api_error_view.dart';
import '../core/widgets/empty_state.dart';
import '../features/students/models/student.dart';
import '../features/students/presentation/student_controller.dart';
import '../features/students/presentation/student_details_sheet.dart';
import '../features/students/presentation/student_form_sheet.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<StudentController>().load());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<StudentController>(
      builder: (context, controller, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Étudiants'),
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
          onPressed: controller.filieres.isEmpty
              ? null
              : () => _openForm(context, controller),
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Ajouter'),
        ),
        body: _body(controller),
      ),
    );
  }

  Widget _body(StudentController controller) {
    if (controller.isLoading && controller.students.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Chargement des étudiants',
        ),
      );
    }
    if (controller.errorMessage != null && controller.students.isEmpty) {
      return ApiErrorView(
        message: controller.errorMessage!,
        onRetry: () => unawaited(controller.refresh()),
      );
    }

    final visibleStudents = controller.filteredStudents;
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: 1 + (visibleStudents.isEmpty ? 1 : visibleStudents.length),
        itemBuilder: (context, index) {
          if (index == 0) return _listHeader(controller);
          if (visibleStudents.isEmpty) {
            return SizedBox(
              height: 190,
              child: EmptyState(
                message: controller.students.isEmpty
                    ? 'Aucun étudiant disponible.'
                    : 'Aucun étudiant ne correspond à ces critères.',
                icon: Icons.school_outlined,
              ),
            );
          }
          return _studentCard(context, controller, visibleStudents[index - 1]);
        },
      ),
    );
  }

  Widget _listHeader(StudentController controller) {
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
              labelText: 'Rechercher un étudiant',
              hintText: 'Nom, prénom, identifiant ou email',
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
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: controller.selectedFiliereId ?? 0,
            decoration: const InputDecoration(
              labelText: 'Filtrer par filière',
              prefixIcon: Icon(Icons.account_tree_outlined),
            ),
            items: [
              const DropdownMenuItem<int>(
                value: 0,
                child: Text('Toutes les filières'),
              ),
              for (final filiere in controller.filieres)
                DropdownMenuItem<int>(
                  value: filiere.idFiliere,
                  child: Text(
                    '${filiere.codeFiliere} — ${filiere.nomFiliere}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) => controller.setFiliereFilter(id == 0 ? null : id),
          ),
          if (controller.filieres.isEmpty && controller.errorMessage == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Aucune filière disponible : la création d’un étudiant nécessite une filière.',
              ),
            ),
          if (controller.isLoading && controller.students.isNotEmpty) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (controller.errorMessage != null &&
              controller.students.isNotEmpty) ...[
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

  Widget _studentCard(
    BuildContext context,
    StudentController controller,
    Student student,
  ) {
    final filiereName = student.filiere == null
        ? 'Filière non renseignée'
        : 'Filière : ${student.filiere!.codeFiliere}';
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: ListTile(
        onTap: () => _openDetails(context, controller, student),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
          child: Text(
            student.firstNameStudent.isEmpty
                ? '?'
                : student.firstNameStudent[0].toUpperCase(),
          ),
        ),
        title: Text(
          student.fullName,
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
                student.username,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                student.emailStudent,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(filiereName, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        trailing: PopupMenuButton<_StudentAction>(
          tooltip: 'Actions étudiant',
          onSelected: (action) {
            switch (action) {
              case _StudentAction.details:
                _openDetails(context, controller, student);
                break;
              case _StudentAction.edit:
                _openForm(context, controller, student: student);
                break;
              case _StudentAction.delete:
                _confirmDelete(context, controller, student);
                break;
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: _StudentAction.details,
              child: ListTile(
                leading: Icon(Icons.visibility_outlined),
                title: Text('Profil et moyenne'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: _StudentAction.edit,
              child: ListTile(
                leading: Icon(Icons.edit_outlined),
                title: Text('Modifier'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: _StudentAction.delete,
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
    StudentController controller, {
    Student? student,
  }) async {
    final savedStudent = await showStudentFormSheet(
      context,
      controller: controller,
      student: student,
      filieres: controller.filieres,
    );
    if (!mounted || !context.mounted || savedStudent == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          student == null
              ? 'Étudiant ajouté avec succès.'
              : 'Étudiant modifié avec succès.',
        ),
      ),
    );
  }

  Future<void> _openDetails(
    BuildContext context,
    StudentController controller,
    Student student,
  ) {
    return showStudentDetailsSheet(
      context,
      idStudent: student.idStudent,
      controller: controller,
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    StudentController controller,
    Student student,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer l’étudiant ?'),
        content: Text(
          'Voulez-vous vraiment supprimer ${student.fullName} ? '
          'Cette action est irréversible.',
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
    await runApiAction(
      context,
      () => controller.deleteStudent(student.idStudent),
      successMessage: 'Étudiant supprimé avec succès.',
    );
  }
}

enum _StudentAction { details, edit, delete }
