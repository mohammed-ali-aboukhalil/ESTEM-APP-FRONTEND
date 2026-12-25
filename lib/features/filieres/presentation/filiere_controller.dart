import 'package:flutter/foundation.dart';

import '../../../core/network/api_exceptions.dart';
import '../../students/models/filiere.dart';
import '../data/filiere_repository.dart';
import '../models/classement_entry.dart';
import '../models/filiere_request.dart';

class FiliereController extends ChangeNotifier {
  FiliereController({required this.repository});

  final FiliereRepository repository;

  List<Filiere> _filieres = const [];
  String? _errorMessage;
  bool _isLoading = false;
  bool _hasLoaded = false;
  Future<void>? _loadOperation;

  List<Filiere> get filieres => List.unmodifiable(_filieres);
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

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

  Future<Filiere> createFiliere(FiliereRequest request) async {
    final filiere = await repository.createFiliere(request);
    _filieres = [..._filieres, filiere];
    notifyListeners();
    return filiere;
  }

  Future<Filiere> updateFiliere(int idFiliere, FiliereRequest request) async {
    final filiere = await repository.updateFiliere(idFiliere, request);
    _filieres = [
      for (final existing in _filieres)
        if (existing.idFiliere == idFiliere) filiere else existing,
    ];
    notifyListeners();
    return filiere;
  }

  Future<void> deleteFiliere(int idFiliere) async {
    await repository.deleteFiliere(idFiliere);
    _filieres = _filieres
        .where((filiere) => filiere.idFiliere != idFiliere)
        .toList(growable: false);
    notifyListeners();
  }

  Future<List<ClassementEntry>> getClassement(int idFiliere) =>
      repository.getClassement(idFiliere);

  Future<void> _load() async {
    try {
      _filieres = await repository.getFilieres();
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
