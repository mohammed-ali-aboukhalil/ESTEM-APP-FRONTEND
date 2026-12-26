import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exceptions.dart';
import '../models/professeur.dart';
import '../models/professeur_requests.dart';
import 'professeur_controller.dart';
import 'professeur_form_validator.dart';

Future<Professeur?> showProfesseurFormSheet(
  BuildContext context, {
  required ProfesseurController controller,
  Professeur? professeur,
}) {
  return showModalBottomSheet<Professeur>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ChangeNotifierProvider.value(
      value: controller,
      child: ProfesseurFormSheet(professeur: professeur),
    ),
  );
}

class ProfesseurFormSheet extends StatefulWidget {
  const ProfesseurFormSheet({this.professeur, super.key});

  final Professeur? professeur;

  @override
  State<ProfesseurFormSheet> createState() => _ProfesseurFormSheetState();
}

class _ProfesseurFormSheetState extends State<ProfesseurFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _usernameController = TextEditingController(
    text: widget.professeur?.username ?? '',
  );
  final _passwordController = TextEditingController();
  late final _nomController = TextEditingController(
    text: widget.professeur?.nom ?? '',
  );
  late final _prenomController = TextEditingController(
    text: widget.professeur?.prenom ?? '',
  );
  late final _emailController = TextEditingController(
    text: widget.professeur?.email ?? '',
  );
  late final _specialiteController = TextEditingController(
    text: widget.professeur?.specialite ?? '',
  );
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.professeur != null;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController
      ..clear()
      ..dispose();
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _specialiteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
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
                      _isEditing
                          ? 'Modifier le professeur'
                          : 'Nouveau professeur',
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
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Nom d’utilisateur',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: ProfesseurFormValidator.username,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Mot de passe',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          validator: ProfesseurFormValidator.password,
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _nomController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nom',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        validator: (value) =>
                            ProfesseurFormValidator.requiredName(
                              value,
                              'Le nom',
                            ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _prenomController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Prénom',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        validator: (value) =>
                            ProfesseurFormValidator.requiredName(
                              value,
                              'Le prénom',
                            ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: ProfesseurFormValidator.email,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _specialiteController,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Spécialité',
                          prefixIcon: Icon(Icons.school_outlined),
                        ),
                        validator: ProfesseurFormValidator.specialite,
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
      final controller = context.read<ProfesseurController>();
      final professeur = _isEditing
          ? await controller.updateProfesseur(
              widget.professeur!.idProfesseur,
              ProfesseurUpdateRequest(
                nom: _nomController.text.trim(),
                prenom: _prenomController.text.trim(),
                email: _emailController.text.trim(),
                specialite: _specialiteController.text.trim(),
              ),
            )
          : await controller.createProfesseur(
              ProfesseurCreateRequest(
                username: _usernameController.text.trim(),
                password: _passwordController.text,
                nom: _nomController.text.trim(),
                prenom: _prenomController.text.trim(),
                email: _emailController.text.trim(),
                specialite: _specialiteController.text.trim(),
              ),
            );
      if (mounted) Navigator.pop(context, professeur);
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
