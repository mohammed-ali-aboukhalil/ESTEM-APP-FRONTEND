import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exceptions.dart';
import '../../students/models/filiere.dart';
import '../models/filiere_request.dart';
import 'filiere_controller.dart';
import 'filiere_form_validator.dart';

Future<Filiere?> showFiliereFormSheet(
  BuildContext context, {
  required FiliereController controller,
  Filiere? filiere,
  required List<Filiere> existingFilieres,
}) {
  return showModalBottomSheet<Filiere>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ChangeNotifierProvider.value(
      value: controller,
      child: FiliereFormSheet(
        filiere: filiere,
        existingFilieres: existingFilieres,
      ),
    ),
  );
}

class FiliereFormSheet extends StatefulWidget {
  const FiliereFormSheet({
    required this.existingFilieres,
    this.filiere,
    super.key,
  });

  final List<Filiere> existingFilieres;
  final Filiere? filiere;

  @override
  State<FiliereFormSheet> createState() => _FiliereFormSheetState();
}

class _FiliereFormSheetState extends State<FiliereFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _codeController = TextEditingController(
    text: widget.filiere?.codeFiliere ?? '',
  );
  late final _nameController = TextEditingController(
    text: widget.filiere?.nomFiliere ?? '',
  );
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.filiere != null;

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: FractionallySizedBox(
        heightFactor: 0.62,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Modifier la filière' : 'Nouvelle filière',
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
                      TextFormField(
                        controller: _codeController,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Code de filière',
                          hintText: 'Ex. SDDI',
                          prefixIcon: Icon(Icons.tag),
                        ),
                        validator: (value) => FiliereFormValidator.code(
                          value,
                          existingFilieres: widget.existingFilieres,
                          editingId: widget.filiere?.idFiliere,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Nom de filière',
                          prefixIcon: Icon(Icons.account_tree_outlined),
                        ),
                        validator: FiliereFormValidator.name,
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
      final request = FiliereRequest(
        codeFiliere: _codeController.text.trim(),
        nomFiliere: _nameController.text.trim(),
      );
      final controller = context.read<FiliereController>();
      final filiere = _isEditing
          ? await controller.updateFiliere(widget.filiere!.idFiliere, request)
          : await controller.createFiliere(request);
      if (mounted) Navigator.pop(context, filiere);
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
