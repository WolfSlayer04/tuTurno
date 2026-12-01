import 'package:flutter/foundation.dart';

import '../data/repositories/session_repository.dart';
import '../services/auth_service.dart';

class LoginViewModel extends ChangeNotifier {
  LoginViewModel({
    required AuthService auth,
    required SessionRepository session,
  })  : _auth = auth,
        _session = session;

  final AuthService _auth;
  final SessionRepository _session;
  bool _disposed = false;

  bool obscure = true;
  bool loading = false;

  void toggleObscure() {
    obscure = !obscure;
    notifyListeners();
  }

  /// Null si la sesión quedó abierta.
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    loading = true;
    notifyListeners();
    final error = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    if (_disposed) return null;
    loading = false;
    notifyListeners();
    if (error != null) return error;
    if (!_session.isAuthenticated) return 'No se pudo abrir la sesión';
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class RegisterViewModel extends ChangeNotifier {
  RegisterViewModel({
    required AuthService auth,
    required SessionRepository session,
  })  : _auth = auth,
        _session = session;

  final AuthService _auth;
  final SessionRepository _session;
  bool _disposed = false;

  bool obscure = true;
  bool acceptTerms = false;
  bool loading = false;

  void toggleObscure() {
    obscure = !obscure;
    notifyListeners();
  }

  void setAcceptTerms(bool value) {
    acceptTerms = value;
    notifyListeners();
  }

  Future<String?> register({
    required String email,
    required String password,
    required String confirmPassword,
    required String fullName,
  }) async {
    loading = true;
    notifyListeners();
    final error = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
      confirmPassword: confirmPassword,
      fullName: fullName,
      acceptTerms: acceptTerms,
    );
    if (_disposed) return null;
    loading = false;
    notifyListeners();
    if (error != null) return error;
    if (!_session.isAuthenticated) return 'No se pudo crear la cuenta';
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
