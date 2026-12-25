import '../../modules/models/module_item.dart';
import '../../students/models/student.dart';

abstract final class NoteFormValidator {
  static String? value(String? value) {
    final input = value?.trim().replaceAll(',', '.') ?? '';
    final grade = double.tryParse(input);
    if (grade == null || !grade.isFinite || grade < 0 || grade > 20) {
      return 'La note doit être comprise entre 0 et 20.';
    }
    return null;
  }

  static double? parseValue(String? value) {
    final input = value?.trim().replaceAll(',', '.') ?? '';
    final grade = double.tryParse(input);
    if (grade == null || !grade.isFinite || grade < 0 || grade > 20) {
      return null;
    }
    return grade;
  }

  static DateTime? parseDate(String? value) {
    final input = value?.trim() ?? '';
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(input)) return null;
    final date = DateTime.tryParse(input);
    if (date == null ||
        date.year.toString().padLeft(4, '0') != input.substring(0, 4) ||
        date.month.toString().padLeft(2, '0') != input.substring(5, 7) ||
        date.day.toString().padLeft(2, '0') != input.substring(8, 10)) {
      return null;
    }
    return date;
  }

  static String? date(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) return 'La date d’examen est obligatoire.';
    final date = parseDate(input);
    if (date == null) return 'Saisissez une date valide au format AAAA-MM-JJ.';
    final today = DateTime.now();
    if (DateTime(
      date.year,
      date.month,
      date.day,
    ).isAfter(DateTime(today.year, today.month, today.day))) {
      return 'La date d’examen ne peut pas être dans le futur.';
    }
    return null;
  }

  static String? student(int? idStudent) {
    if (idStudent == null || idStudent <= 0) {
      return 'Sélectionnez un étudiant.';
    }
    return null;
  }

  static String? module(int? idModule) {
    if (idModule == null || idModule <= 0) {
      return 'Sélectionnez un module.';
    }
    return null;
  }

  static String? matchingFiliere(Student? student, ModuleItem? module) {
    if (student == null || module == null) return null;
    return matchingFiliereIds(student.filiere?.idFiliere, module.idFiliere);
  }

  static String? matchingFiliereIds(
    int? studentFiliereId,
    int? moduleFiliereId,
  ) {
    if (studentFiliereId == null || moduleFiliereId == null) {
      return 'La filière de l’étudiant ou du module est indisponible.';
    }
    if (studentFiliereId != moduleFiliereId) {
      return 'L’étudiant doit appartenir à la filière du module.';
    }
    return null;
  }
}
