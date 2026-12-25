import 'package:flutter/foundation.dart';

import '../../../core/network/api_exceptions.dart';
import '../../filieres/data/filiere_repository.dart';
import '../../professeurs/data/professeur_repository.dart';
import '../../professeurs/models/professeur.dart';
import '../../students/models/filiere.dart';
import '../data/module_repository.dart';
import '../models/module_item.dart';
import '../models/module_requests.dart';

class ModuleController extends ChangeNotifier {
  ModuleController({
    required this.moduleRepository,
    required this.filiereRepository,
    required this.professeurRepository,
  });

  final ModuleRepository moduleRepository;
  final FiliereRepository filiereRepository;
  final ProfesseurRepository professeurRepository;

  List<ModuleItem> _modules = const [];
  List<Filiere> _filieres = const [];
  List<Professeur> _professeurs = const [];
  String _searchQuery = '';
  String? _errorMessage;
  bool _isLoading = false;
  bool _hasLoaded = false;
  Future<void>? _loadOperation;

  List<ModuleItem> get modules => List.unmodifiable(_modules);
  List<Filiere> get filieres => List.unmodifiable(_filieres);
  List<Professeur> get professeurs => List.unmodifiable(_professeurs);
  String get searchQuery => _searchQuery;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

  List<ModuleItem> get filteredModules {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return List.unmodifiable(_modules);

    return _modules
        .where((module) {
          final filiere = filiereFor(module);
          final professeur = professeurFor(module);
          return module.nomModule.toLowerCase().contains(query) ||
              module.idModule.toString().contains(query) ||
              module.coefficient.toString().contains(query) ||
              (module.nomFiliere?.toLowerCase().contains(query) ?? false) ||
              (module.nomProfesseur?.toLowerCase().contains(query) ?? false) ||
              (filiere?.codeFiliere.toLowerCase().contains(query) ?? false) ||
              (filiere?.nomFiliere.toLowerCase().contains(query) ?? false) ||
              (professeur?.fullName.toLowerCase().contains(query) ?? false) ||
              (professeur?.username.toLowerCase().contains(query) ?? false) ||
              (professeur?.specialite?.toLowerCase().contains(query) ?? false);
        })
        .toList(growable: false);
  }

  Future<void> load({bool force = false}) {
    final activeOperation = _loadOperation;
    if (activeOperation != null) return activeOperation;
    if (_hasLoaded && !force) return Future<void>.value();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final operation = _load();
    _loadOperation = operation;
    return operation.whenComplete(() {
      if (identical(_loadOperation, operation)) _loadOperation = null;
    });
  }

  Future<void> refresh() => load(force: true);

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    notifyListeners();
  }

  Filiere? filiereFor(ModuleItem module) {
    for (final filiere in _filieres) {
      if (filiere.idFiliere == module.idFiliere) return filiere;
    }
    return null;
  }

  Professeur? professeurFor(ModuleItem module) {
    for (final professeur in _professeurs) {
      if (professeur.idProfesseur == module.idProfesseur) return professeur;
    }
    return null;
  }

  Future<ModuleItem> createModule(ModuleCreateRequest request) async {
    final module = await moduleRepository.createModule(request);
    _modules = [..._modules, module];
    notifyListeners();
    return module;
  }

  Future<ModuleItem> updateModule(
    int idModule,
    ModuleUpdateRequest request,
  ) async {
    final module = await moduleRepository.updateModule(idModule, request);
    _modules = [
      for (final existing in _modules)
        if (existing.idModule == idModule) module else existing,
    ];
    notifyListeners();
    return module;
  }

  Future<void> deleteModule(int idModule) async {
    await moduleRepository.deleteModule(idModule);
    _modules = _modules
        .where((module) => module.idModule != idModule)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<Object>([
        moduleRepository.getModules(),
        filiereRepository.getFilieres(),
        professeurRepository.getProfesseurs(),
      ]);
      _modules = results[0] as List<ModuleItem>;
      _filieres = results[1] as List<Filiere>;
      _professeurs = results[2] as List<Professeur>;
      _errorMessage = null;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _hasLoaded = true;
      _isLoading = false;
      notifyListeners();
    }
  }
}
