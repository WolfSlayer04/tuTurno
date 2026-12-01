import 'package:flutter_test/flutter_test.dart';
import 'package:tu_turno/core/security/input_validator.dart';
import 'package:tu_turno/core/security/password_hasher.dart';

void main() {
  final validator = InputValidator();
  final hasher = PasswordHasher();

  test('rechaza contraseña corta y acepta una con letra y número', () {
    expect(validator.password('abc'), isNotNull);
    expect(validator.password('clave123'), isNull);
    expect(validator.email('no-es-correo'), isNotNull);
    expect(validator.email('ana@correo.com'), isNull);
  });

  test('el hash no es la contraseña y verifica con la misma sal', () {
    const password = 'clave123';
    const salt = 'abc123';
    final hash = hasher.hash(password, salt);
    expect(hash, isNot(password));
    expect(hasher.matches(hash, hasher.hash(password, salt)), isTrue);
    expect(hasher.matches(hash, hasher.hash('otra1234', salt)), isFalse);
  });
}
