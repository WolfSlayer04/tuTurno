import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter_test/flutter_test.dart';
import 'package:tu_turno/core/errors/auth_error_message.dart';
import 'package:tu_turno/models/app_user.dart';

void main() {
  group('AppUser', () {
    test('fromJson/toJson conserva los campos (serialización)', () {
      final now = DateTime.now();
      final user = AppUser(
        uid: 'abc123',
        email: 'ana@correo.com',
        displayName: 'Ana García',
        photoUrl: 'https://foto.png',
        location: 'Plaza Grande',
        createdAt: now,
      );

      final restored = AppUser.fromJson(user.toJson());

      expect(restored.uid, user.uid);
      expect(restored.email, user.email);
      expect(restored.displayName, user.displayName);
      expect(restored.photoUrl, user.photoUrl);
      expect(restored.location, user.location);
      expect(restored.createdAt, now);
    });

    test('fromJson tolera un documento con campos ausentes', () {
      final user = AppUser.fromJson(const {});
      expect(user.uid, '');
      expect(user.email, '');
      expect(user.displayName, '');
      expect(user.photoUrl, isNull);
      expect(user.createdAt, isNull);
    });

    test('firstName e initials derivan del nombre', () {
      const user = AppUser(uid: '1', email: 'a@b.com', displayName: 'Ana López');
      expect(user.firstName, 'Ana');
      expect(user.initials, 'AL');
    });

    test('firstName recurre al correo sin nombre', () {
      const user = AppUser(uid: '1', email: 'pedro@correo.com', displayName: '');
      expect(user.firstName, 'pedro');
    });
  });

  group('AuthErrorMessage', () {
    test('mapea códigos de Firebase a español', () {
      expect(
        AuthErrorMessage.fromCode('invalid-credential'),
        contains('incorrectos'),
      );
      expect(AuthErrorMessage.fromCode('email-already-in-use'), contains('existe'));
      expect(AuthErrorMessage.fromCode('weak-password'), contains('8 caracteres'));
      expect(AuthErrorMessage.fromCode('network-request-failed'), contains('Internet'));
      expect(
        AuthErrorMessage.fromCode('operation-not-allowed'),
        contains('Authentication'),
      );
      expect(AuthErrorMessage.fromCode('codigo-desconocido'), contains('Intenta'));
    });

    test('no filtra detalles internos en la excepción por defecto', () {
      final message = AuthErrorMessage.fromException(Exception('stacktrace secreta'));
      expect(message.contains('stacktrace'), isFalse);
    });

    test('mapea FirebaseAuthException por código', () {
      final error = FirebaseAuthException(code: 'user-not-found');
      expect(AuthErrorMessage.fromException(error), contains('incorrectos'));
    });
  });
}
