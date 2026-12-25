import 'package:estem_admin_app/features/modules/models/module_item.dart';
import 'package:estem_admin_app/features/notes/presentation/note_form_validator.dart';
import 'package:estem_admin_app/features/students/models/filiere.dart';
import 'package:estem_admin_app/features/students/models/student.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('validates notes within the backend range 0 through 20', () {
    expect(NoteFormValidator.value(null), isNotNull);
    expect(NoteFormValidator.value('-0.1'), isNotNull);
    expect(NoteFormValidator.value('20.01'), isNotNull);
    expect(NoteFormValidator.value('NaN'), isNotNull);
    expect(NoteFormValidator.value('Infinity'), isNotNull);
    expect(NoteFormValidator.value('0'), isNull);
    expect(NoteFormValidator.value('20'), isNull);
    expect(NoteFormValidator.parseValue('14,5'), 14.5);
  });

  test('requires a valid date that is not in the future', () {
    expect(NoteFormValidator.date(''), isNotNull);
    expect(NoteFormValidator.date('2026-02-30'), isNotNull);
    expect(NoteFormValidator.date('30/04/2026'), isNotNull);

    final today = DateTime.now();
    final todayText = _formatDate(today);
    final tomorrowText = _formatDate(today.add(const Duration(days: 1)));
    expect(NoteFormValidator.date(todayText), isNull);
    expect(NoteFormValidator.date(tomorrowText), isNotNull);
  });

  test('requires valid identifiers and the same student/module filiere', () {
    expect(NoteFormValidator.student(null), isNotNull);
    expect(NoteFormValidator.student(17), isNull);
    expect(NoteFormValidator.module(null), isNotNull);
    expect(NoteFormValidator.module(8), isNull);

    final sameFiliereStudent = Student(
      idStudent: 17,
      username: 'sara17',
      firstNameStudent: 'Sara',
      lastNameStudent: 'Ali',
      emailStudent: 'sara@example.test',
      filiere: const Filiere(
        idFiliere: 4,
        codeFiliere: 'GI',
        nomFiliere: 'Informatique',
      ),
    );
    const sameFiliereModule = ModuleItem(
      idModule: 8,
      nomModule: 'Algorithms',
      coefficient: 2,
      idFiliere: 4,
      nomFiliere: 'Informatique',
      idProfesseur: 12,
      nomProfesseur: 'Ali',
    );
    const otherFiliereModule = ModuleItem(
      idModule: 9,
      nomModule: 'Networks',
      coefficient: 2,
      idFiliere: 5,
      nomFiliere: 'Networks',
      idProfesseur: 12,
      nomProfesseur: 'Ali',
    );

    expect(
      NoteFormValidator.matchingFiliere(sameFiliereStudent, sameFiliereModule),
      isNull,
    );
    expect(
      NoteFormValidator.matchingFiliere(sameFiliereStudent, otherFiliereModule),
      isNotNull,
    );
    expect(NoteFormValidator.matchingFiliere(null, null), isNull);
  });
}

String _formatDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
