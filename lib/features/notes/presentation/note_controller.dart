import 'package:flutter/foundation.dart';

import '../../../core/network/api_exceptions.dart';
import '../../modules/data/module_repository.dart';
import '../../modules/models/module_item.dart';
import '../../students/data/student_repository.dart';
import '../../students/models/student.dart';
import '../data/note_repository.dart';
import '../models/note_item.dart';
import '../models/note_requests.dart';

class NoteController extends ChangeNotifier {
  NoteController({
    required this.noteRepository,
    required this.studentRepository,
    required this.moduleRepository,
  });

  final NoteRepository noteRepository;
  final StudentRepository studentRepository;
  final ModuleRepository moduleRepository;

  List<NoteItem> _notes = const [];
  List<Student> _students = const [];
  List<ModuleItem> _modules = const [];
  String _searchQuery = '';
  int? _selectedStudentId;
  int? _selectedModuleId;
  String? _errorMessage;
  bool _isLoading = false;
  bool _hasLoaded = false;
  Future<void>? _loadOperation;

  List<NoteItem> get notes => List.unmodifiable(_notes);
  List<Student> get students => List.unmodifiable(_students);
  List<ModuleItem> get modules => List.unmodifiable(_modules);
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  int? get selectedStudentId => _selectedStudentId;
  int? get selectedModuleId => _selectedModuleId;

  List<NoteItem> get filteredNotes {
    final query = _searchQuery.trim().toLowerCase();
    return _notes
        .where(
          (note) =>
              (_selectedStudentId == null ||
                  note.idStudent == _selectedStudentId) &&
              (_selectedModuleId == null ||
                  note.idModule == _selectedModuleId) &&
              (query.isEmpty ||
                  note.nomCompletStudent.toLowerCase().contains(query) ||
                  note.nomModule.toLowerCase().contains(query) ||
                  note.idNote.toString().contains(query) ||
                  note.idStudent.toString().contains(query) ||
                  note.idModule.toString().contains(query) ||
                  note.valeur.toString().contains(query) ||
                  note.dateExamen.toIso8601String().contains(query)),
        )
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

  void setStudentFilter(int? idStudent) {
    if (_selectedStudentId == idStudent) return;
    _selectedStudentId = idStudent;
    notifyListeners();
  }

  void setModuleFilter(int? idModule) {
    if (_selectedModuleId == idModule) return;
    _selectedModuleId = idModule;
    notifyListeners();
  }

  Future<NoteItem> createNote(NoteCreateRequest request) async {
    final note = await noteRepository.createNote(request);
    _notes = [..._notes, note];
    notifyListeners();
    return note;
  }

  Future<NoteItem> updateNote(int idNote, NoteUpdateRequest request) async {
    final note = await noteRepository.updateNote(idNote, request);
    _notes = [
      for (final existing in _notes)
        if (existing.idNote == idNote) note else existing,
    ];
    notifyListeners();
    return note;
  }

  Future<void> deleteNote(int idNote) async {
    await noteRepository.deleteNote(idNote);
    _notes = _notes
        .where((note) => note.idNote != idNote)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<Object>([
        noteRepository.getNotes(),
        studentRepository.getStudents(),
        moduleRepository.getModules(),
      ]);
      _notes = results[0] as List<NoteItem>;
      _students = results[1] as List<Student>;
      _modules = results[2] as List<ModuleItem>;
      if (!_students.any(
        (student) => student.idStudent == _selectedStudentId,
      )) {
        _selectedStudentId = null;
      }
      if (!_modules.any((module) => module.idModule == _selectedModuleId)) {
        _selectedModuleId = null;
      }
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
