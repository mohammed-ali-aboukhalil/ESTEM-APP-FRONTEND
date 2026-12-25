import 'package:estem_admin_app/features/filieres/presentation/filiere_form_validator.dart';
import 'package:estem_admin_app/features/students/models/filiere.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const existing = [
    Filiere(idFiliere: 1, codeFiliere: 'SDDI', nomFiliere: 'Data'),
    Filiere(idFiliere: 2, codeFiliere: 'GI', nomFiliere: 'Informatique'),
  ];

  test('validates required fields and backend length limits', () {
    expect(
      FiliereFormValidator.code('', existingFilieres: existing),
      isNotNull,
    );
    expect(
      FiliereFormValidator.code('x' * 51, existingFilieres: existing),
      isNotNull,
    );
    expect(FiliereFormValidator.name(' '), isNotNull);
    expect(FiliereFormValidator.name('n' * 151), isNotNull);
    expect(
      FiliereFormValidator.code('BIO', existingFilieres: existing),
      isNull,
    );
    expect(FiliereFormValidator.name('Biologie'), isNull);
  });

  test(
    'checks code uniqueness like the backend and permits editing same code',
    () {
      expect(
        FiliereFormValidator.code('sddi', existingFilieres: existing),
        'Ce code de filière est déjà utilisé.',
      );
      expect(
        FiliereFormValidator.code(
          'sddi',
          existingFilieres: existing,
          editingId: 1,
        ),
        isNull,
      );
    },
  );
}
