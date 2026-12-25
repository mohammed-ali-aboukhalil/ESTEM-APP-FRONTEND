import 'package:estem_admin_app/features/professeurs/presentation/professeur_form_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProfesseurFormValidator', () {
    test('validates username and password constraints', () {
      expect(ProfesseurFormValidator.username(' '), isNotNull);
      expect(ProfesseurFormValidator.username('ab'), isNotNull);
      expect(ProfesseurFormValidator.username('professor'), isNull);
      expect(ProfesseurFormValidator.username('u' * 51), isNotNull);

      expect(ProfesseurFormValidator.password('  '), isNotNull);
      expect(ProfesseurFormValidator.password('1234567'), isNotNull);
      expect(ProfesseurFormValidator.password('SecurePass1'), isNull);
      expect(ProfesseurFormValidator.password('p' * 101), isNotNull);
    });

    test('validates required names, email, and specialty limits', () {
      expect(ProfesseurFormValidator.requiredName('', 'Le nom'), isNotNull);
      expect(ProfesseurFormValidator.requiredName('Ali', 'Le nom'), isNull);
      expect(
        ProfesseurFormValidator.requiredName('n' * 101, 'Le nom'),
        isNotNull,
      );

      expect(ProfesseurFormValidator.email(''), isNotNull);
      expect(ProfesseurFormValidator.email('invalid-email'), isNotNull);
      expect(ProfesseurFormValidator.email('prof@example.test'), isNull);
      expect(
        ProfesseurFormValidator.email('x' * 250 + '@test.test'),
        isNotNull,
      );

      expect(ProfesseurFormValidator.specialite(' '), isNotNull);
      expect(ProfesseurFormValidator.specialite('Physique'), isNull);
      expect(ProfesseurFormValidator.specialite('s' * 101), isNotNull);
    });
  });
}
