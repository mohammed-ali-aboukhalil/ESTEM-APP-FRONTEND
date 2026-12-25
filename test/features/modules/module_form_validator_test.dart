import 'package:estem_admin_app/features/modules/presentation/module_form_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ModuleFormValidator', () {
    test('validates the module name and backend length limit', () {
      expect(ModuleFormValidator.name(' '), isNotNull);
      expect(ModuleFormValidator.name('Algorithmique'), isNull);
      expect(ModuleFormValidator.name('n' * 256), isNotNull);
    });

    test('accepts only finite positive coefficients', () {
      expect(ModuleFormValidator.coefficient(''), isNotNull);
      expect(ModuleFormValidator.coefficient('abc'), isNotNull);
      expect(ModuleFormValidator.coefficient('0'), isNotNull);
      expect(ModuleFormValidator.coefficient('-1'), isNotNull);
      expect(ModuleFormValidator.coefficient('NaN'), isNotNull);
      expect(ModuleFormValidator.coefficient('Infinity'), isNotNull);
      expect(ModuleFormValidator.parseCoefficient('2,5'), 2.5);
    });

    test('requires positive filiere and professor identifiers', () {
      expect(ModuleFormValidator.filiere(null), isNotNull);
      expect(ModuleFormValidator.filiere(0), isNotNull);
      expect(ModuleFormValidator.filiere(7), isNull);
      expect(ModuleFormValidator.professeur(null), isNotNull);
      expect(ModuleFormValidator.professeur(0), isNotNull);
      expect(ModuleFormValidator.professeur(12), isNull);
    });
  });
}
