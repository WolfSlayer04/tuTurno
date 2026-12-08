import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/auth_error_message.dart';
import '../data/repositories/auth_repository.dart';
import '../models/app_user.dart';

enum AuthStatus { idle, loading, success, failure }

/// ViewModel de autenticación (patrón MVVM sobre `provider`).
///
/// Expone el estado de sesión y las operaciones de acceso a la UI, traduciendo
/// cualquier error a un mensaje en español listo para mostrar.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository) {
    _subscription = _repository.authStateChanges().listen((user) {
      _user = user;
      _bindProfile(user?.uid);
      notifyListeners();
    });
  }

  final AuthRepository _repository;
  StreamSubscription<AppUser?>? _subscription;
  StreamSubscription<AppUser?>? _profileSubscription;

  AppUser? _user;
  AppUser? _profile;
  String? _boundUid;
  AuthStatus _status = AuthStatus.idle;
  String? _errorMessage;

  AppUser? get user => _user ?? _repository.currentUser;

  /// Perfil guardado en Firestore (`users/{uid}`), actualizado en tiempo
  /// real: lo que se muestra en la pantalla de Perfil es lo que hay en la
  /// base de datos, no un valor en memoria.
  AppUser? get profile => _profile ?? _user;

  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == AuthStatus.loading;
  bool get isAuthenticated => user != null;

  /// Escucha `users/{uid}` mientras haya sesión y la deja al cerrarla.
  void _bindProfile(String? uid) {
    if (uid == _boundUid) return;
    _boundUid = uid;
    _profileSubscription?.cancel();
    _profileSubscription = null;
    _profile = null;
    if (uid == null) return;

    _profileSubscription = _repository.watchProfile(uid).listen((profile) {
      _profile = profile;
      notifyListeners();
    });
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) =>
      _execute(
        () => _repository.signInWithEmail(email: email, password: password),
      );

  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
  }) =>
      _execute(
        () => _repository.signUpWithEmail(
          email: email,
          password: password,
          fullName: fullName,
        ),
      );

  Future<bool> signInWithGoogle() => _execute(_repository.signInWithGoogle);

  /// Guarda los datos editados del perfil en Firestore (y en Firebase Auth).
  ///
  /// Actualización optimista: el ViewModel muestra los cambios de inmediato
  /// y el stream `watchProfile` los confirma desde la base de datos.
  Future<bool> updateProfile(AppUser updates) async {
    final ok = await _execute(() => _repository.updateProfile(updates));
    if (ok) {
      _profile = updates;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> sendPasswordReset({required String email}) =>
      _execute(() => _repository.sendPasswordReset(email: email));

  Future<void> signOut() async {
    try {
      await _repository.signOut();
    } catch (e) {
      _errorMessage = AuthErrorMessage.fromException(e);
      _status = AuthStatus.failure;
      notifyListeners();
    }
  }

  /// Limpia el último error (por ejemplo al cerrar un SnackBar).
  void clearError() {
    if (_errorMessage == null && _status != AuthStatus.failure) return;
    _errorMessage = null;
    _status = AuthStatus.idle;
    notifyListeners();
  }

  Future<bool> _execute(Future<Object?> Function() action) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      _status = AuthStatus.success;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = AuthErrorMessage.fromException(error);
      _status = AuthStatus.failure;
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }
}
