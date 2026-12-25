import 'package:flutter/foundation.dart';

import '../../../core/network/api_exceptions.dart';
import '../../modules/models/module_item.dart';
import '../../notes/models/note_item.dart';
import '../../students/models/student_average.dart';
import '../data/student_workspace_repository.dart';
import '../models/student_ranking.dart';

class StudentWorkspaceController extends ChangeNotifier {
  StudentWorkspaceController({required this.repository});

  final StudentWorkspaceRepository repository;

  List<ModuleItem> _modules = const [];
  List<NoteItem> _notes = const [];
  StudentAverage? _average;
  StudentRanking? _ranking;
  String _moduleSearchQuery = '';
  String _noteSearchQuery = '';
  int? _selectedModuleId;
  String? _modulesError;
  String? _notesError;
  String? _averageError;
  String? _rankingError;
  bool _rankingUnavailable = false;
  bool _isLoadingModules = false;
  bool _isLoadingNotes = false;
  bool _isLoadingAverage = false;
  bool _isLoadingRanking = false;
  bool _hasLoadedModules = false;
  bool _hasLoadedNotes = false;
  bool _hasLoadedAverage = false;
  bool _hasLoadedRanking = false;
  Future<void>? _modulesOperation;
  Future<void>? _notesOperation;
  Future<void>? _averageOperation;
  Future<void>? _rankingOperation;

  List<ModuleItem> get modules => List.unmodifiable(_modules);
  List<NoteItem> get notes => List.unmodifiable(_notes);
  StudentAverage? get average => _average;
  StudentRanking? get ranking => _ranking;
  String? get modulesError => _modulesError;
  String? get notesError => _notesError;
  String? get averageError => _averageError;
  String? get rankingError => _rankingError;
  bool get rankingUnavailable => _rankingUnavailable;
  bool get isLoadingModules => _isLoadingModules;
  bool get isLoadingNotes => _isLoadingNotes;
  bool get isLoadingAverage => _isLoadingAverage;
  bool get isLoadingRanking => _isLoadingRanking;
  bool get hasLoadedModules => _hasLoadedModules;
  bool get hasLoadedNotes => _hasLoadedNotes;
  bool get hasLoadedAverage => _hasLoadedAverage;
  bool get hasLoadedRanking => _hasLoadedRanking;
  String get moduleSearchQuery => _moduleSearchQuery;
  String get noteSearchQuery => _noteSearchQuery;
  int? get selectedModuleId => _selectedModuleId;

  List<ModuleItem> get filteredModules {
    final query = _moduleSearchQuery.trim().toLowerCase();
    if (query.isEmpty) return List.unmodifiable(_modules);
    return _modules
        .where(
          (module) =>
              module.nomModule.toLowerCase().contains(query) ||
              (module.nomFiliere?.toLowerCase().contains(query) ?? false) ||
              (module.nomProfesseur?.toLowerCase().contains(query) ?? false) ||
              module.idModule.toString().contains(query),
        )
        .toList(growable: false);
  }

  List<NoteItem> get filteredNotes {
    final query = _noteSearchQuery.trim().toLowerCase();
    return _notes
        .where(
          (note) =>
              (_selectedModuleId == null ||
                  note.idModule == _selectedModuleId) &&
              (query.isEmpty ||
                  note.nomModule.toLowerCase().contains(query) ||
                  note.dateExamen.toIso8601String().contains(query)),
        )
        .toList(growable: false);
  }

  List<({int id, String name})> get noteModuleOptions {
    final byId = <int, String>{};
    for (final note in _notes) {
      byId.putIfAbsent(note.idModule, () => note.nomModule);
    }
    return [
      for (final entry in byId.entries) (id: entry.key, name: entry.value),
    ];
  }

  Future<void> loadAll() => Future.wait<void>([
    loadModules(),
    loadNotes(),
    loadAverage(),
    loadRanking(),
  ]);

  Future<void> refreshAll() => Future.wait<void>([
    loadModules(force: true),
    loadNotes(force: true),
    loadAverage(force: true),
    loadRanking(force: true),
  ]);

  Future<void> loadModules({bool force = false}) {
    final activeOperation = _modulesOperation;
    if (activeOperation != null) return activeOperation;
    if (_hasLoadedModules && !force) return Future<void>.value();
    _isLoadingModules = true;
    _modulesError = null;
    notifyListeners();
    final operation = _fetchModules();
    _modulesOperation = operation;
    return operation.whenComplete(() {
      if (identical(_modulesOperation, operation)) _modulesOperation = null;
    });
  }

  Future<void> loadNotes({bool force = false}) {
    final activeOperation = _notesOperation;
    if (activeOperation != null) return activeOperation;
    if (_hasLoadedNotes && !force) return Future<void>.value();
    _isLoadingNotes = true;
    _notesError = null;
    notifyListeners();
    final operation = _fetchNotes();
    _notesOperation = operation;
    return operation.whenComplete(() {
      if (identical(_notesOperation, operation)) _notesOperation = null;
    });
  }

  Future<void> loadAverage({bool force = false}) {
    final activeOperation = _averageOperation;
    if (activeOperation != null) return activeOperation;
    if (_hasLoadedAverage && !force) return Future<void>.value();
    _isLoadingAverage = true;
    _averageError = null;
    notifyListeners();
    final operation = _fetchAverage();
    _averageOperation = operation;
    return operation.whenComplete(() {
      if (identical(_averageOperation, operation)) _averageOperation = null;
    });
  }

  Future<void> loadRanking({bool force = false}) {
    final activeOperation = _rankingOperation;
    if (activeOperation != null) return activeOperation;
    if (_hasLoadedRanking && !force) return Future<void>.value();
    _isLoadingRanking = true;
    _rankingError = null;
    _rankingUnavailable = false;
    notifyListeners();
    final operation = _fetchRanking();
    _rankingOperation = operation;
    return operation.whenComplete(() {
      if (identical(_rankingOperation, operation)) _rankingOperation = null;
    });
  }

  void setModuleSearchQuery(String value) {
    if (_moduleSearchQuery == value) return;
    _moduleSearchQuery = value;
    notifyListeners();
  }

  void setNoteSearchQuery(String value) {
    if (_noteSearchQuery == value) return;
    _noteSearchQuery = value;
    notifyListeners();
  }

  void setModuleFilter(int? idModule) {
    if (_selectedModuleId == idModule) return;
    _selectedModuleId = idModule;
    notifyListeners();
  }

  Future<void> _fetchModules() async {
    try {
      _modules = await repository.getMyModules();
      _modulesError = null;
    } on ApiException catch (error) {
      _modulesError = error.message;
    } finally {
      _hasLoadedModules = true;
      _isLoadingModules = false;
      notifyListeners();
    }
  }

  Future<void> _fetchNotes() async {
    try {
      _notes = await repository.getMyNotes();
      if (!_notes.any((note) => note.idModule == _selectedModuleId)) {
        _selectedModuleId = null;
      }
      _notesError = null;
    } on ApiException catch (error) {
      _notesError = error.message;
    } finally {
      _hasLoadedNotes = true;
      _isLoadingNotes = false;
      notifyListeners();
    }
  }

  Future<void> _fetchAverage() async {
    try {
      _average = await repository.getMyAverage();
      _averageError = null;
    } on ApiException catch (error) {
      _averageError = error.message;
    } finally {
      _hasLoadedAverage = true;
      _isLoadingAverage = false;
      notifyListeners();
    }
  }

  Future<void> _fetchRanking() async {
    try {
      _ranking = await repository.getMyRanking();
      _rankingError = null;
      _rankingUnavailable = false;
    } on ApiNotFoundException {
      _ranking = null;
      _rankingError = null;
      _rankingUnavailable = true;
    } on ApiException catch (error) {
      _rankingError = error.message;
    } finally {
      _hasLoadedRanking = true;
      _isLoadingRanking = false;
      notifyListeners();
    }
  }
}
