import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/widgets/empty_state.dart';
import '../app/widgets/workspace_components.dart';
import '../features/professor_space/models/professor_student.dart';
import '../features/professor_space/presentation/professor_workspace_controller.dart';

class ProfessorStudentsScreen extends StatefulWidget {
  const ProfessorStudentsScreen({super.key});

  @override
  State<ProfessorStudentsScreen> createState() =>
      _ProfessorStudentsScreenState();
}

class _ProfessorStudentsScreenState extends State<ProfessorStudentsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(context.read<ProfessorWorkspaceController>().loadStudents());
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
        onRefresh: () => controller.loadStudents(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: controller.setStudentSearchQuery,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'Rechercher un étudiant',
                      hintText: 'Nom, prénom ou identifiant',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Effacer la recherche',
                              onPressed: () {
                                _searchController.clear();
                                controller.setStudentSearchQuery('');
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Actualiser les étudiants',
                  onPressed: controller.isLoadingStudents
                      ? null
                      : () => unawaited(controller.loadStudents(force: true)),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (controller.filiereOptions.isNotEmpty) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<int?>(
                initialValue: controller.selectedFiliereId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Filtrer par filière',
                  prefixIcon: Icon(Icons.account_tree_outlined),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Toutes les filières'),
                  ),
                  for (final filiere in controller.filiereOptions)
                    DropdownMenuItem<int?>(
                      value: filiere.idFiliere,
                      child: Text(
                        '${filiere.codeFiliere} — ${filiere.nomFiliere}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: controller.setFiliereFilter,
              ),
            ],
            if (controller.isLoadingStudents && !controller.hasLoadedStudents)
              const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              if (controller.isLoadingStudents) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(),
              ],
              if (controller.studentsError != null) ...[
                const SizedBox(height: 8),
                WorkspaceInlineError(
                  message: controller.studentsError!,
                  onRetry: () =>
                      unawaited(controller.loadStudents(force: true)),
                ),
              ],
              const SizedBox(height: 8),
              if (controller.studentsError == null &&
                  controller.students.isEmpty)
                const SizedBox(
                  height: 200,
                  child: EmptyState(
                    message: 'Aucun étudiant accessible pour vos modules.',
                    icon: Icons.school_outlined,
                  ),
                )
              else if (controller.studentsError == null &&
                  controller.filteredStudents.isEmpty)
                const SizedBox(
                  height: 200,
                  child: EmptyState(
                    message: 'Aucun étudiant ne correspond aux critères.',
                    icon: Icons.search_off_outlined,
                  ),
                )
              else
                for (final student in controller.filteredStudents)
                  _StudentCard(student: student),
            ],
          ],
        ),
      ),
    );
  }
}

class _StudentCard extends StatelessWidget {
  const _StudentCard({required this.student});

  final ProfessorStudent student;

  @override
  Widget build(BuildContext context) {
    final trimmedFirstName = student.firstNameStudent.trim();
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Text(
            trimmedFirstName.isEmpty ? '?' : trimmedFirstName[0].toUpperCase(),
          ),
        ),
        title: Text(
          student.fullName,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Étudiant #${student.idStudent}\n'
          '${student.filiere.codeFiliere} — ${student.filiere.nomFiliere}',
        ),
        isThreeLine: true,
      ),
    );
  }
}
