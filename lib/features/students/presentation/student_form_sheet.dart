import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exceptions.dart';
import '../models/filiere.dart';
import '../models/student.dart';
import '../models/student_requests.dart';
import 'student_controller.dart';
import 'student_form_validator.dart';

Future<Student?> showStudentFormSheet(
  BuildContext context, {
  required StudentController controller,
  Student? student,
  required List<Filiere> filieres,
}) {
  return showModalBottomSheet<Student>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ChangeNotifierProvider.value(
      value: controller,
      child: StudentFormSheet(student: student, filieres: filieres),
    ),
  );
}

class StudentFormSheet extends StatefulWidget {
  const StudentFormSheet({required this.filieres, this.student, super.key});

  final List<Filiere> filieres;
  final Student? student;

  @override
  State<StudentFormSheet> createState() => _StudentFormSheetState();
}

class _StudentFormSheetState extends State<StudentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _usernameController = TextEditingController(
    text: widget.student?.username ?? '',
  );
  final _passwordController = TextEditingController();
  late final _firstNameController = TextEditingController(
    text: widget.student?.firstNameStudent ?? '',
  );
  late final _lastNameController = TextEditingController(
    text: widget.student?.lastNameStudent ?? '',
  );
  late final _emailController = TextEditingController(
    text: widget.student?.emailStudent ?? '',
  );
  int? _selectedFiliereId;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.student != null;

  @override
  void initState() {
    super.initState();
    final currentFiliereId = widget.student?.filiere?.idFiliere;
    _selectedFiliereId =
        widget.filieres.any((filiere) => filiere.idFiliere == currentFiliereId)
        ? currentFiliereId
        : null;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController
      ..clear()
      ..dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: FractionallySizedBox(
        heightFactor: 0.88,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Modifier l’étudiant' : 'Nouvel étudiant',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    tooltip: 'Fermer',
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_isEditing) ...[
                        TextFormField(
                          controller: _usernameController,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Nom d’utilisateur',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: StudentFormValidator.username,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: const InputDecoration(
                            labelText: 'Mot de passe',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          validator: StudentFormValidator.password,
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _firstNameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Prénom',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        validator: (value) => StudentFormValidator.requiredName(
                          value,
                          'Le prénom',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _lastNameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nom',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        validator: (value) =>
                            StudentFormValidator.requiredName(value, 'Le nom'),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: StudentFormValidator.email,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<int>(
                        initialValue: _selectedFiliereId,
                        decoration: const InputDecoration(
                          labelText: 'Filière',
                          prefixIcon: Icon(Icons.account_tree_outlined),
                        ),
                        items: [
                          for (final filiere in widget.filieres)
                            DropdownMenuItem(
                              value: filiere.idFiliere,
                              child: Text(
                                '${filiere.codeFiliere} — ${filiere.nomFiliere}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _isSaving
                            ? null
                            : (value) =>
                                  setState(() => _selectedFiliereId = value),
                        validator: (_) =>
                            StudentFormValidator.filiere(_selectedFiliereId),
                      ),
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
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _save,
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final controller = context.read<StudentController>();
      final filiereId = _selectedFiliereId!;
      final student = _isEditing
          ? await controller.updateStudent(
              widget.student!.idStudent,
              StudentUpdateRequest(
                firstNameStudent: _firstNameController.text.trim(),
                lastNameStudent: _lastNameController.text.trim(),
                emailStudent: _emailController.text.trim(),
                idFiliere: filiereId,
              ),
            )
          : await controller.createStudent(
              StudentCreateRequest(
                username: _usernameController.text.trim(),
                password: _passwordController.text,
                firstNameStudent: _firstNameController.text.trim(),
                lastNameStudent: _lastNameController.text.trim(),
                emailStudent: _emailController.text.trim(),
                idFiliere: filiereId,
              ),
            );
      if (mounted) Navigator.pop(context, student);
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
