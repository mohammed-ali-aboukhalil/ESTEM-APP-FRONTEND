import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exceptions.dart';
import '../models/admin_account.dart';
import '../models/admin_requests.dart';
import 'admin_controller.dart';
import 'admin_form_validator.dart';

Future<AdminAccount?> showAdminFormSheet(
  BuildContext context, {
  required AdminController controller,
  AdminAccount? admin,
}) {
  return showModalBottomSheet<AdminAccount>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ChangeNotifierProvider.value(
      value: controller,
      child: AdminFormSheet(admin: admin),
    ),
  );
}

class AdminFormSheet extends StatefulWidget {
  const AdminFormSheet({this.admin, super.key});

  final AdminAccount? admin;

  @override
  State<AdminFormSheet> createState() => _AdminFormSheetState();
}

class _AdminFormSheetState extends State<AdminFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _usernameController = TextEditingController(
    text: widget.admin?.username ?? '',
  );
  final _passwordController = TextEditingController();
  late final _nomController = TextEditingController(
    text: widget.admin?.nom ?? '',
  );
  late final _prenomController = TextEditingController(
    text: widget.admin?.prenom ?? '',
  );
  late final _emailController = TextEditingController(
    text: widget.admin?.email ?? '',
  );
  bool _isPasswordVisible = false;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.admin != null;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.clear();
    _passwordController.dispose();
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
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
                          ? 'Modifier l’administrateur'
                          : 'Nouvel administrateur',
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
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  children: [
                    if (_isEditing) ...[
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Nom d’utilisateur',
                          prefixIcon: Icon(Icons.alternate_email),
                        ),
                        child: Text(_usernameController.text),
                      ),
                      const SizedBox(height: 14),
                    ] else ...[
                      TextFormField(
                        controller: _usernameController,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Nom d’utilisateur',
                          prefixIcon: Icon(Icons.alternate_email),
                        ),
                        validator: AdminFormValidator.username,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: !_isPasswordVisible,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: 'Mot de passe',
                          helperText: 'De 8 à 100 caractères.',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _isPasswordVisible
                                ? 'Masquer le mot de passe'
                                : 'Afficher le mot de passe',
                            onPressed: () => setState(
                              () => _isPasswordVisible = !_isPasswordVisible,
                            ),
                            icon: Icon(
                              _isPasswordVisible
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                          ),
                        ),
                        validator: AdminFormValidator.password,
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextFormField(
                      controller: _nomController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Nom',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) =>
                          AdminFormValidator.name(value, 'Le nom'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _prenomController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Prénom',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) =>
                          AdminFormValidator.name(value, 'Le prénom'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Adresse email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: AdminFormValidator.email,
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
      final controller = context.read<AdminController>();
      final admin = _isEditing
          ? await controller.updateAdmin(
              widget.admin!.idAdmin,
              AdminUpdateRequest(
                nom: _nomController.text.trim(),
                prenom: _prenomController.text.trim(),
                email: _emailController.text.trim(),
              ),
            )
          : await controller.createAdmin(
              AdminCreateRequest(
                username: _usernameController.text.trim(),
                password: _passwordController.text,
                nom: _nomController.text.trim(),
                prenom: _prenomController.text.trim(),
                email: _emailController.text.trim(),
              ),
            );
      if (mounted) Navigator.pop(context, admin);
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
