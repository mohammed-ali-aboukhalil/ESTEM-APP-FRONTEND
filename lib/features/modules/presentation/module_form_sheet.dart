import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exceptions.dart';
import '../../students/models/filiere.dart';
import '../../professeurs/models/professeur.dart';
import '../models/module_item.dart';
import '../models/module_requests.dart';
import 'module_controller.dart';
import 'module_form_validator.dart';

Future<ModuleItem?> showModuleFormSheet(
  BuildContext context, {
  required ModuleController controller,
  ModuleItem? module,
  required List<Filiere> filieres,
  required List<Professeur> professeurs,
}) {
  return showModalBottomSheet<ModuleItem>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ChangeNotifierProvider.value(
      value: controller,
      child: ModuleFormSheet(
        module: module,
        filieres: filieres,
        professeurs: professeurs,
      ),
    ),
  );
}

class ModuleFormSheet extends StatefulWidget {
  const ModuleFormSheet({
    required this.filieres,
    required this.professeurs,
    this.module,
    super.key,
  });

  final List<Filiere> filieres;
  final List<Professeur> professeurs;
  final ModuleItem? module;

  @override
  State<ModuleFormSheet> createState() => _ModuleFormSheetState();
}

class _ModuleFormSheetState extends State<ModuleFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.module?.nomModule ?? '',
  );
  late final _coefficientController = TextEditingController(
    text: widget.module?.coefficient.toString() ?? '',
  );
  int? _selectedFiliereId;
  int? _selectedProfesseurId;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.module != null;

  @override
  void initState() {
    super.initState();
    final moduleFiliereId = widget.module?.idFiliere;
    final moduleProfesseurId = widget.module?.idProfesseur;
    _selectedFiliereId =
        widget.filieres.any((filiere) => filiere.idFiliere == moduleFiliereId)
        ? moduleFiliereId
        : null;
    _selectedProfesseurId =
        widget.professeurs.any(
          (professeur) => professeur.idProfesseur == moduleProfesseurId,
        )
        ? moduleProfesseurId
        : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _coefficientController.dispose();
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
                      _isEditing ? 'Modifier le module' : 'Nouveau module',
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
                        controller: _nameController,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nom du module',
                          prefixIcon: Icon(Icons.menu_book_outlined),
                        ),
                        validator: ModuleFormValidator.name,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _coefficientController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: false,
                        ),
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Coefficient',
                          prefixIcon: Icon(Icons.calculate_outlined),
                        ),
                        validator: ModuleFormValidator.coefficient,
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
                            ModuleFormValidator.filiere(_selectedFiliereId),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<int>(
                        initialValue: _selectedProfesseurId,
                        decoration: const InputDecoration(
                          labelText: 'Professeur',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        items: [
                          for (final professeur in widget.professeurs)
                            DropdownMenuItem(
                              value: professeur.idProfesseur,
                              child: Text(
                                '${professeur.fullName}'
                                '${professeur.specialite?.isNotEmpty ?? false ? ' • ${professeur.specialite}' : ''}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _isSaving
                            ? null
                            : (value) =>
                                  setState(() => _selectedProfesseurId = value),
                        validator: (_) => ModuleFormValidator.professeur(
                          _selectedProfesseurId,
                        ),
                      ),
                      if (widget.filieres.isEmpty ||
                          widget.professeurs.isEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Une filière et un professeur doivent exister pour '
                          'enregistrer un module.',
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
      final coefficient = ModuleFormValidator.parseCoefficient(
        _coefficientController.text,
      )!;
      final idFiliere = _selectedFiliereId!;
      final idProfesseur = _selectedProfesseurId!;
      final controller = context.read<ModuleController>();
      final module = _isEditing
          ? await controller.updateModule(
              widget.module!.idModule,
              ModuleUpdateRequest(
                nomModule: _nameController.text.trim(),
                coefficient: coefficient,
                idFiliere: idFiliere,
                idProfesseur: idProfesseur,
              ),
            )
          : await controller.createModule(
              ModuleCreateRequest(
                nomModule: _nameController.text.trim(),
                coefficient: coefficient,
                idFiliere: idFiliere,
                idProfesseur: idProfesseur,
              ),
            );
      if (mounted) Navigator.pop(context, module);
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
