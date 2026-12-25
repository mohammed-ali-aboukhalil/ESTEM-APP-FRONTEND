import 'package:flutter/foundation.dart';

import '../../../core/network/api_exceptions.dart';
import '../data/professeur_repository.dart';
import '../models/professeur.dart';
import '../models/professeur_requests.dart';

class ProfesseurController extends ChangeNotifier {
  ProfesseurController({required this.repository});

  final ProfesseurRepository repository;

  List<Professeur> _professeurs = const [];
  String _searchQuery = '';
  String? _errorMessage;
  bool _isLoading = false;
  bool _hasLoaded = false;
  Future<void>? _loadOperation;

  List<Professeur> get professeurs => List.unmodifiable(_professeurs);
  String get searchQuery => _searchQuery;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

  List<Professeur> get filteredProfesseurs {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return List.unmodifiable(_professeurs);

    return _professeurs
        .where((professeur) {
          return professeur.fullName.toLowerCase().contains(query) ||
              professeur.username.toLowerCase().contains(query) ||
              professeur.email.toLowerCase().contains(query) ||
              (professeur.specialite?.toLowerCase().contains(query) ?? false);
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

  Future<Professeur> createProfesseur(ProfesseurCreateRequest request) async {
    final professeur = await repository.createProfesseur(request);
    _professeurs = [..._professeurs, professeur];
    notifyListeners();
    return professeur;
  }

  Future<Professeur> updateProfesseur(
    int idProfesseur,
    ProfesseurUpdateRequest request,
  ) async {
    final professeur = await repository.updateProfesseur(idProfesseur, request);
    _professeurs = [
      for (final existing in _professeurs)
        if (existing.idProfesseur == idProfesseur) professeur else existing,
    ];
    notifyListeners();
    return professeur;
  }

  Future<void> deleteProfesseur(int idProfesseur) async {
    await repository.deleteProfesseur(idProfesseur);
    _professeurs = _professeurs
        .where((professeur) => professeur.idProfesseur != idProfesseur)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> _load() async {
    try {
      _professeurs = await repository.getProfesseurs();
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
