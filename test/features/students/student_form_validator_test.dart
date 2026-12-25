import 'package:estem_admin_app/features/students/presentation/student_form_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudentFormValidator', () {
    test('validates username length from the backend contract', () {
      expect(StudentFormValidator.username('  '), isNotNull);
      expect(StudentFormValidator.username('ab'), isNotNull);
      expect(StudentFormValidator.username('sara17'), isNull);
      expect(StudentFormValidator.username('a' * 51), isNotNull);
    });

    test('validates required password length from the backend contract', () {
      expect(StudentFormValidator.password('  '), isNotNull);
      expect(StudentFormValidator.password('short7'), isNotNull);
      expect(StudentFormValidator.password('Password8'), isNull);
      expect(StudentFormValidator.password('p' * 101), isNotNull);
    });

    test('validates student names and maximum length', () {
      expect(StudentFormValidator.requiredName(' ', 'Le prénom'), isNotNull);
      expect(StudentFormValidator.requiredName('Sara', 'Le prénom'), isNull);
      expect(StudentFormValidator.requiredName('n' * 101, 'Le nom'), isNotNull);
    });

    test('validates email and filiere selection', () {
      expect(StudentFormValidator.email(''), isNotNull);
      expect(StudentFormValidator.email('not-an-email'), isNotNull);
      expect(StudentFormValidator.email('sara@example.test'), isNull);
      expect(
        StudentFormValidator.email('${'a' * 250}@example.test'),
        isNotNull,
      );
      expect(StudentFormValidator.filiere(null), isNotNull);
      expect(StudentFormValidator.filiere(0), isNotNull);
      expect(StudentFormValidator.filiere(4), isNull);
    });
  });
}
