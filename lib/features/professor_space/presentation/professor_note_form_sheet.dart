import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exceptions.dart';
import '../../modules/models/module_item.dart';
import '../../notes/models/note_item.dart';
import '../../notes/models/note_requests.dart';
import '../../notes/presentation/note_form_validator.dart';
import '../models/professor_student.dart';
import 'professor_workspace_controller.dart';

Future<NoteItem?> showProfessorNoteFormSheet(
  BuildContext context, {
  required ProfessorWorkspaceController controller,
  required List<ProfessorStudent> students,
  required List<ModuleItem> modules,
  NoteItem? note,
}) {
  return showModalBottomSheet<NoteItem>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ChangeNotifierProvider.value(
      value: controller,
      child: ProfessorNoteFormSheet(
        students: students,
        modules: modules,
        note: note,
      ),
    ),
  );
}

class ProfessorNoteFormSheet extends StatefulWidget {
  const ProfessorNoteFormSheet({
    required this.students,
    required this.modules,
    this.note,
    super.key,
  });

  final List<ProfessorStudent> students;
  final List<ModuleItem> modules;
  final NoteItem? note;

  @override
  State<ProfessorNoteFormSheet> createState() => _ProfessorNoteFormSheetState();
}

class _ProfessorNoteFormSheetState extends State<ProfessorNoteFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _valueController = TextEditingController(
    text: widget.note?.valeur.toString() ?? '',
  );
  late final _dateController = TextEditingController(
    text: widget.note == null ? '' : _dateOnly(widget.note!.dateExamen),
  );
  int? _selectedStudentId;
  int? _selectedModuleId;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    if (note != null &&
        widget.students.any((student) => student.idStudent == note.idStudent)) {
      _selectedStudentId = note.idStudent;
    }
    if (note != null &&
        widget.modules.any((module) => module.idModule == note.idModule)) {
      _selectedModuleId = note.idModule;
    }
  }

  @override
  void dispose() {
    _valueController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.9,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Modifier la note' : 'Ajouter une note',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fermer',
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: _selectedStudentId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Étudiant',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      items: [
                        for (final student in widget.students)
                          DropdownMenuItem(
                            value: student.idStudent,
                            child: Text(
                              '${student.fullName} • #${student.idStudent}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _isSaving
                          ? null
                          : (value) =>
                                setState(() => _selectedStudentId = value),
                      validator: (_) =>
                          NoteFormValidator.student(_selectedStudentId),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      initialValue: _selectedModuleId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Module',
                        prefixIcon: Icon(Icons.menu_book_outlined),
                      ),
                      items: [
                        for (final module in widget.modules)
                          DropdownMenuItem(
                            value: module.idModule,
                            child: Text(
                              '${module.nomModule} • #${module.idModule}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _isSaving
                          ? null
                          : (value) =>
                                setState(() => _selectedModuleId = value),
                      validator: (_) {
                        final requiredError = NoteFormValidator.module(
                          _selectedModuleId,
                        );
                        if (requiredError != null) return requiredError;
                        return NoteFormValidator.matchingFiliereIds(
                          _studentForSelection?.filiere.idFiliere,
                          _moduleForSelection?.idFiliere,
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _valueController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Note sur 20',
                        prefixIcon: Icon(Icons.grade_outlined),
                      ),
                      validator: NoteFormValidator.value,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _dateController,
                      keyboardType: TextInputType.datetime,
                      decoration: const InputDecoration(
                        labelText: 'Date d’examen (AAAA-MM-JJ)',
                        hintText: '2026-04-30',
                        prefixIcon: Icon(Icons.calendar_today_outlined),
                      ),
                      validator: NoteFormValidator.date,
                    ),
                    if (widget.students.isEmpty || widget.modules.isEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Les listes personnelles doivent contenir un étudiant '
                        'et un module.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      _isSaving ||
                          widget.students.isEmpty ||
                          widget.modules.isEmpty
                      ? null
                      : _save,
                  icon: _isSaving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Enregistrement…' : 'Enregistrer'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  ProfessorStudent? get _studentForSelection {
    for (final student in widget.students) {
      if (student.idStudent == _selectedStudentId) return student;
    }
    return null;
  }

  ModuleItem? get _moduleForSelection {
    for (final module in widget.modules) {
      if (module.idModule == _selectedModuleId) return module;
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final value = NoteFormValidator.parseValue(_valueController.text)!;
      final date = NoteFormValidator.parseDate(_dateController.text)!;
      final request = NoteCreateRequest(
        valeur: value,
        dateExamen: _dateOnly(date),
        idStudent: _selectedStudentId!,
        idModule: _selectedModuleId!,
      );
      final controller = context.read<ProfessorWorkspaceController>();
      final saved = _isEditing
          ? await controller.updateNote(
              widget.note!.idNote,
              NoteUpdateRequest(
                valeur: request.valeur,
                dateExamen: request.dateExamen,
                idStudent: request.idStudent,
                idModule: request.idModule,
              ),
            )
          : await controller.createNote(request);
      if (mounted) Navigator.pop(context, saved);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.message;
          _isSaving = false;
        });
      }
    } finally {
      if (mounted && _isSaving) setState(() => _isSaving = false);
    }
  }
}

String _dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
