import 'package:flutter_test/flutter_test.dart';
import 'package:tu_turno/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('acepta correos válidos', () {
      expect(Validators.email('usuario@correo.com'), isNull);
      expect(Validators.email('  juan.perez+app@dominio.com.mx  '), isNull);
    });

    test('rechaza correos inválidos', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
      expect(Validators.email('sin-arroba'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
      expect(Validators.email('a@b.c'), isNotNull);
      expect(Validators.email('hola@dominio'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('exige longitud mínima de 8', () {
      expect(Validators.password('Ab1'), isNotNull);
      expect(Validators.password('Ab1defg'), isNotNull);
      expect(Validators.password('Ab1defgh'), isNull);
    });

    test('exige letras y números', () {
      expect(Validators.password('abcdefgh'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
      expect(Validators.password('abcd1234'), isNull);
    });

    test('campo vacío', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password(null), isNotNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('compara contra la contraseña original', () {
      expect(Validators.confirmPassword('abcd1234', 'abcd1234'), isNull);
      expect(Validators.confirmPassword('otra1234', 'abcd1234'), isNotNull);
      expect(Validators.confirmPassword('', 'abcd1234'), isNotNull);
    });
  });

  group('Validators.fullName', () {
    test('requiere nombre y apellido', () {
      expect(Validators.fullName(''), isNotNull);
      expect(Validators.fullName('Juan'), isNotNull);
      expect(Validators.fullName('Juan Pérez'), isNull);
      expect(Validators.fullName('  María José López  '), isNull);
    });
  });
}
