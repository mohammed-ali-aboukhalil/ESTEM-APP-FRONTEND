import 'package:flutter/foundation.dart';

import '../../../core/network/api_exceptions.dart';
import '../../modules/models/module_item.dart';
import '../../notes/models/note_item.dart';
import '../../notes/models/note_requests.dart';
import '../../students/models/filiere.dart';
import '../data/professor_workspace_repository.dart';
import '../models/professor_student.dart';

class ProfessorWorkspaceController extends ChangeNotifier {
  ProfessorWorkspaceController({required this.repository});

  final ProfessorWorkspaceRepository repository;

  List<ModuleItem> _modules = const [];
  List<ProfessorStudent> _students = const [];
  List<NoteItem> _notes = const [];
  String _moduleSearchQuery = '';
  String _studentSearchQuery = '';
  String _noteSearchQuery = '';
  int? _selectedFiliereId;
  int? _selectedModuleId;
  String? _modulesError;
  String? _studentsError;
  String? _notesError;
  bool _isLoadingModules = false;
  bool _isLoadingStudents = false;
  bool _isLoadingNotes = false;
  bool _hasLoadedModules = false;
  bool _hasLoadedStudents = false;
  bool _hasLoadedNotes = false;
  Future<void>? _modulesOperation;
  Future<void>? _studentsOperation;
  Future<void>? _notesOperation;

  List<ModuleItem> get modules => List.unmodifiable(_modules);
  List<ProfessorStudent> get students => List.unmodifiable(_students);
  List<NoteItem> get notes => List.unmodifiable(_notes);
  String? get modulesError => _modulesError;
  String? get studentsError => _studentsError;
  String? get notesError => _notesError;
  bool get isLoadingModules => _isLoadingModules;
  bool get isLoadingStudents => _isLoadingStudents;
  bool get isLoadingNotes => _isLoadingNotes;
  bool get hasLoadedModules => _hasLoadedModules;
  bool get hasLoadedStudents => _hasLoadedStudents;
  bool get hasLoadedNotes => _hasLoadedNotes;
  String get moduleSearchQuery => _moduleSearchQuery;
  String get studentSearchQuery => _studentSearchQuery;
  String get noteSearchQuery => _noteSearchQuery;
  int? get selectedFiliereId => _selectedFiliereId;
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

  List<Filiere> get filiereOptions {
    final seen = <int>{};
    return _students
        .map((student) => student.filiere)
        .where((filiere) => seen.add(filiere.idFiliere))
        .toList(growable: false);
  }

  List<ProfessorStudent> get filteredStudents {
    final query = _studentSearchQuery.trim().toLowerCase();
    return _students
        .where(
          (student) =>
              (_selectedFiliereId == null ||
                  student.filiere.idFiliere == _selectedFiliereId) &&
              (query.isEmpty ||
                  student.firstNameStudent.toLowerCase().contains(query) ||
                  student.lastNameStudent.toLowerCase().contains(query) ||
                  student.fullName.toLowerCase().contains(query) ||
                  student.idStudent.toString().contains(query) ||
                  student.filiere.codeFiliere.toLowerCase().contains(query) ||
                  student.filiere.nomFiliere.toLowerCase().contains(query)),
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
                  note.nomCompletStudent.toLowerCase().contains(query) ||
                  note.nomModule.toLowerCase().contains(query) ||
                  note.idStudent.toString().contains(query) ||
                  note.valeur.toString().contains(query) ||
                  note.dateExamen.toIso8601String().contains(query)),
        )
        .toList(growable: false);
  }

  Future<void> loadAll() async {
    await Future.wait<void>([loadModules(), loadStudents(), loadNotes()]);
  }

  Future<void> refreshAll() async {
    await Future.wait<void>([
      loadModules(force: true),
      loadStudents(force: true),
      loadNotes(force: true),
    ]);
  }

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

  Future<void> loadStudents({bool force = false}) {
    final activeOperation = _studentsOperation;
    if (activeOperation != null) return activeOperation;
    if (_hasLoadedStudents && !force) return Future<void>.value();
    _isLoadingStudents = true;
    _studentsError = null;
    notifyListeners();
    final operation = _fetchStudents();
    _studentsOperation = operation;
    return operation.whenComplete(() {
      if (identical(_studentsOperation, operation)) _studentsOperation = null;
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

  void setModuleSearchQuery(String value) {
    if (_moduleSearchQuery == value) return;
    _moduleSearchQuery = value;
    notifyListeners();
  }

  void setStudentSearchQuery(String value) {
    if (_studentSearchQuery == value) return;
    _studentSearchQuery = value;
    notifyListeners();
  }

  void setNoteSearchQuery(String value) {
    if (_noteSearchQuery == value) return;
    _noteSearchQuery = value;
    notifyListeners();
  }

  void setFiliereFilter(int? idFiliere) {
    if (_selectedFiliereId == idFiliere) return;
    _selectedFiliereId = idFiliere;
    notifyListeners();
  }

  void setModuleFilter(int? idModule) {
    if (_selectedModuleId == idModule) return;
    _selectedModuleId = idModule;
    notifyListeners();
  }

  Future<NoteItem> createNote(NoteCreateRequest request) async {
    final note = await repository.createNote(request);
    _notes = [..._notes, note];
    notifyListeners();
    return note;
  }

  Future<NoteItem> updateNote(int idNote, NoteUpdateRequest request) async {
    final note = await repository.updateNote(idNote, request);
    _notes = [
      for (final existing in _notes)
        if (existing.idNote == idNote) note else existing,
    ];
    notifyListeners();
    return note;
  }

  Future<void> deleteNote(int idNote) async {
    await repository.deleteNote(idNote);
    _notes = _notes
        .where((note) => note.idNote != idNote)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> _fetchModules() async {
    try {
      _modules = await repository.getMyModules();
      if (!_modules.any((module) => module.idModule == _selectedModuleId)) {
        _selectedModuleId = null;
      }
      _modulesError = null;
    } on ApiException catch (error) {
      _modulesError = error.message;
    } finally {
      _hasLoadedModules = true;
      _isLoadingModules = false;
      notifyListeners();
    }
  }

  Future<void> _fetchStudents() async {
    try {
      _students = await repository.getMyStudents();
      if (!_students.any(
        (student) => student.filiere.idFiliere == _selectedFiliereId,
      )) {
        _selectedFiliereId = null;
      }
      _studentsError = null;
    } on ApiException catch (error) {
      _studentsError = error.message;
    } finally {
      _hasLoadedStudents = true;
      _isLoadingStudents = false;
      notifyListeners();
    }
  }

  Future<void> _fetchNotes() async {
    try {
      _notes = await repository.getMyNotes();
      if (!_modules.any((module) => module.idModule == _selectedModuleId)) {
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
}
