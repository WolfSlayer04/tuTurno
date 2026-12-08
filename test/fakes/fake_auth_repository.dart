import 'dart:async';

import 'package:tu_turno/data/repositories/auth_repository.dart';
import 'package:tu_turno/models/app_user.dart';

/// Implementación en memoria de [AuthRepository] usada por las pruebas de
/// widgets y de integración: nunca toca Firebase.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? user})
      : _user = user,
        _profile = user;

  AppUser? _user;
  AppUser? _profile;
  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();
  final StreamController<AppUser?> _profileController =
      StreamController<AppUser?>.broadcast();

  /// Cuando es `true`, las operaciones lanzan [Exception] (simula fallos).
  bool failWith = false;

  /// Ultimo correo recibido, para aserciones en los tests.
  String? lastEmail;

  /// Último perfil guardado, para aserciones en los tests.
  AppUser? get savedProfile => _profile;

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  Stream<AppUser?> watchProfile(String uid) async* {
    yield _profile;
    yield* _profileController.stream;
  }

  @override
  Future<void> updateProfile(AppUser user) async {
    if (failWith) throw Exception('permission-denied');
    _user = user;
    _profile = user;
    if (!_profileController.isClosed) _profileController.add(user);
    _emit(user);
  }

  @override
  AppUser? get currentUser => _user;

  void _emit(AppUser? user) {
    _user = user;
    if (!_controller.isClosed) _controller.add(user);
  }

  AppUser _buildUser(String email, {String? fullName}) => AppUser(
        uid: 'uid_${email.hashCode}',
        email: email,
        displayName: fullName ?? email.split('@').first,
        createdAt: DateTime.now(),
      );

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    if (failWith) {
      throw Exception('invalid-credential');
    }
    final user = _buildUser(email);
    _emit(user);
    return user;
  }

  @override
  Future<AppUser> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
  }) async {
    lastEmail = email;
    if (failWith) throw Exception('email-already-in-use');
    final user = _buildUser(email, fullName: fullName);
    _emit(user);
    return user;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    if (failWith) throw Exception('canceled');
    final user = _buildUser('google.demo@gmail.com', fullName: 'Google Demo');
    _emit(user);
    return user;
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    lastEmail = email;
    if (failWith) throw Exception('user-not-found');
  }

  @override
  Future<void> signOut() async => _emit(null);

  void dispose() {
    _controller.close();
    _profileController.close();
  }
}
