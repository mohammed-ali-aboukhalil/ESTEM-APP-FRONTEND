import 'package:flutter/foundation.dart';

import '../../../core/network/api_exceptions.dart';
import '../data/student_repository.dart';
import '../models/filiere.dart';
import '../models/student.dart';
import '../models/student_average.dart';
import '../models/student_requests.dart';

class StudentController extends ChangeNotifier {
  StudentController({required this.repository});

  final StudentRepository repository;

  List<Student> _students = const [];
  List<Filiere> _filieres = const [];
  String _searchQuery = '';
  int? _selectedFiliereId;
  String? _errorMessage;
  bool _isLoading = false;
  bool _hasLoaded = false;
  Future<void>? _loadOperation;

  List<Student> get students => List.unmodifiable(_students);
  List<Filiere> get filieres => List.unmodifiable(_filieres);
  String get searchQuery => _searchQuery;
  int? get selectedFiliereId => _selectedFiliereId;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

  List<Student> get filteredStudents {
    final query = _searchQuery.trim().toLowerCase();
    return _students
        .where((student) {
          final matchesQuery =
              query.isEmpty ||
              student.fullName.toLowerCase().contains(query) ||
              student.username.toLowerCase().contains(query) ||
              student.emailStudent.toLowerCase().contains(query);
          final matchesFiliere =
              _selectedFiliereId == null ||
              student.filiere?.idFiliere == _selectedFiliereId;
          return matchesQuery && matchesFiliere;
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

  void setFiliereFilter(int? idFiliere) {
    if (_selectedFiliereId == idFiliere) return;
    _selectedFiliereId = idFiliere;
    notifyListeners();
  }

  Future<Student> createStudent(StudentCreateRequest request) async {
    final student = await repository.createStudent(request);
    _students = [..._students, student];
    notifyListeners();
    return student;
  }

  Future<Student> updateStudent(
    int idStudent,
    StudentUpdateRequest request,
  ) async {
    final student = await repository.updateStudent(idStudent, request);
    _students = [
      for (final existing in _students)
        if (existing.idStudent == idStudent) student else existing,
    ];
    notifyListeners();
    return student;
  }

  Future<void> deleteStudent(int idStudent) async {
    await repository.deleteStudent(idStudent);
    _students = _students
        .where((student) => student.idStudent != idStudent)
        .toList(growable: false);
    notifyListeners();
  }

  Future<Student> getStudentDetails(int idStudent) =>
      repository.getStudentDetails(idStudent);

  Future<StudentAverage> getStudentAverage(int idStudent) =>
      repository.getStudentAverage(idStudent);

  Future<void> _load() async {
    try {
      final results = await Future.wait<Object>([
        repository.getStudents(),
        repository.getFilieres(),
      ]);
      _students = results[0] as List<Student>;
      _filieres = results[1] as List<Filiere>;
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
