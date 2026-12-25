import 'package:estem_admin_app/features/admins/presentation/admin_form_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('enforces backend username bounds of 3 to 50 characters', () {
    expect(AdminFormValidator.username(' '), isNotNull);
    expect(AdminFormValidator.username('ab'), isNotNull);
    expect(AdminFormValidator.username('abc'), isNull);
    expect(AdminFormValidator.username('u' * 50), isNull);
    expect(AdminFormValidator.username('u' * 51), isNotNull);
  });

  test('enforces backend password bounds of 8 to 100 characters', () {
    expect(AdminFormValidator.password('  '), isNotNull);
    expect(AdminFormValidator.password('short7'), isNotNull);
    expect(AdminFormValidator.password('password'), isNull);
    expect(AdminFormValidator.password('p' * 100), isNull);
    expect(AdminFormValidator.password('p' * 101), isNotNull);
  });

  test('requires names with at most 100 characters', () {
    expect(AdminFormValidator.name('', 'Le nom'), isNotNull);
    expect(AdminFormValidator.name('Ali', 'Le nom'), isNull);
    expect(AdminFormValidator.name('n' * 100, 'Le nom'), isNull);
    expect(AdminFormValidator.name('n' * 101, 'Le nom'), isNotNull);
  });

  test('validates required email syntax without inventing a length limit', () {
    expect(AdminFormValidator.email(''), isNotNull);
    expect(AdminFormValidator.email('invalid-email'), isNotNull);
    expect(AdminFormValidator.email('admin@example.test'), isNull);
  });
}
