import 'package:flutter_test/flutter_test.dart';
import 'package:tu_turno/state/auth_viewmodel.dart';

import '../fakes/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  late AuthViewModel viewModel;

  setUp(() {
    repository = FakeAuthRepository();
    viewModel = AuthViewModel(repository);
  });

  tearDown(() => viewModel.dispose());

  test('inicia sin sesión', () async {
    await pumpEventQueue();
    expect(viewModel.user, isNull);
    expect(viewModel.isAuthenticated, isFalse);
    expect(viewModel.status, AuthStatus.idle);
  });

  group('signInWithEmail', () {
    test('exitoso: cambia estado a success y expone el usuario', () async {
      final ok = await viewModel.signInWithEmail(
        email: 'ana@correo.com',
        password: 'Abcdefg1',
      );

      expect(ok, isTrue);
      expect(viewModel.status, AuthStatus.success);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.isAuthenticated, isTrue);
      expect(viewModel.user?.email, 'ana@correo.com');
      expect(repository.lastEmail, 'ana@correo.com');
    });

    test('fallido: publica mensaje de error en español', () async {
      repository.failWith = true;

      final ok = await viewModel.signInWithEmail(
        email: 'ana@correo.com',
        password: 'malapass',
      );

      expect(ok, isFalse);
      expect(viewModel.status, AuthStatus.failure);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.isAuthenticated, isFalse);
    });

    test('expone isLoading durante la operación', () async {
      final future = viewModel.signInWithEmail(
        email: 'ana@correo.com',
        password: 'Abcdefg1',
      );
      expect(viewModel.isLoading, isTrue);
      await future;
      expect(viewModel.isLoading, isFalse);
    });
  });

  group('signUpWithEmail', () {
    test('crea la sesión con el nombre indicado', () async {
      final ok = await viewModel.signUpWithEmail(
        email: 'nuevo@correo.com',
        password: 'Abcdefg1',
        fullName: 'Ana García',
      );

      expect(ok, isTrue);
      expect(viewModel.user?.displayName, 'Ana García');
      expect(viewModel.isAuthenticated, isTrue);
    });

    test('propaga el error del repositorio', () async {
      repository.failWith = true;
      final ok = await viewModel.signUpWithEmail(
        email: 'nuevo@correo.com',
        password: 'Abcdefg1',
        fullName: 'Ana García',
      );
      expect(ok, isFalse);
      expect(viewModel.status, AuthStatus.failure);
    });
  });

  test('signInWithGoogle cierra la sesión con un usuario de Google', () async {
    final ok = await viewModel.signInWithGoogle();
    expect(ok, isTrue);
    expect(viewModel.user?.displayName, 'Google Demo');
  });

  test('signOut limpia la sesión', () async {
    await viewModel.signInWithEmail(email: 'a@b.com', password: 'Abcdefg1');
    await viewModel.signOut();
    await pumpEventQueue();

    expect(viewModel.user, isNull);
    expect(viewModel.isAuthenticated, isFalse);
  });

  test('sendPasswordReset devuelve false y mensaje si falla', () async {
    repository.failWith = true;
    final ok = await viewModel.sendPasswordReset(email: 'nobody@correo.com');

    expect(ok, isFalse);
    expect(viewModel.errorMessage, isNotNull);
  });

  test('clearError limpia el último error', () async {
    repository.failWith = true;
    await viewModel.signInWithEmail(email: 'a@b.com', password: 'x');
    expect(viewModel.errorMessage, isNotNull);

    viewModel.clearError();
    expect(viewModel.errorMessage, isNull);
    expect(viewModel.status, AuthStatus.idle);
  });

  group('perfil (Firestore)', () {
    test('updateProfile guarda y refleja los cambios al instante', () async {
      await viewModel.signInWithEmail(email: 'ana@correo.com', password: 'Abcdefg1');
      await pumpEventQueue();

      final updated = viewModel.user!.copyWith(
        displayName: 'Ana López Pérez',
        phone: '9991234567',
        location: 'Centro, Mérida',
      );
      final ok = await viewModel.updateProfile(updated);

      expect(ok, isTrue);
      expect(viewModel.profile?.displayName, 'Ana López Pérez');
      expect(viewModel.profile?.phone, '9991234567');
      expect(viewModel.profile?.location, 'Centro, Mérida');
      // El repositorio recibió el guardado (se puede asertar).
      expect(repository.savedProfile?.phone, '9991234567');
    });

    test('el stream del perfil notifica cambios externos', () async {
      await viewModel.signInWithEmail(email: 'ana@correo.com', password: 'Abcdefg1');
      await pumpEventQueue();

      final external = viewModel.user!.copyWith(displayName: 'Ana García');
      await repository.updateProfile(external);
      await pumpEventQueue();

      expect(viewModel.profile?.displayName, 'Ana García');
    });

    test('updateProfile publica el error si el repositorio falla', () async {
      await viewModel.signInWithEmail(email: 'ana@correo.com', password: 'Abcdefg1');
      repository.failWith = true;

      final ok = await viewModel.updateProfile(
        viewModel.user!.copyWith(displayName: 'X'),
      );

      expect(ok, isFalse);
      expect(viewModel.errorMessage, isNotNull);
    });
  });
}
