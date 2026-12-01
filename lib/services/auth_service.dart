import '../core/security/input_validator.dart';
import '../core/security/password_hasher.dart';
import '../data/local/local_database.dart';
import '../data/repositories/session_repository.dart';

/// Acceso local con la misma forma que Firebase Auth.
///
/// `signInWithEmailAndPassword` y `createUserWithEmailAndPassword` son los
/// nombres del SDK. Aquí comprueban un hash en Hive. Con proyecto Firebase,
/// el cuerpo se sustituye por las llamadas de [FirebaseLogin].
class AuthService {
  AuthService({
    LocalDatabase? database,
    required SessionRepository session,
    PasswordHasher? hasher,
    InputValidator? validator,
  })  : _db = database ?? LocalDatabase.instance,
        _session = session,
        _hasher = hasher ?? PasswordHasher(),
        _validator = validator ?? InputValidator();

  final LocalDatabase _db;
  final SessionRepository _session;
  final PasswordHasher _hasher;
  final InputValidator _validator;
  final Map<String, int> _failures = {};

  static const _maxAttempts = 5;

  Future<String?> createUserWithEmailAndPassword({
    required String email,
    required String password,
    required String confirmPassword,
    required String fullName,
    required bool acceptTerms,
  }) async {
    if (!acceptTerms) return 'Acepta términos y condiciones';
    final nameError = _validator.personName(fullName);
    if (nameError != null) return nameError;
    final emailError = _validator.email(email);
    if (emailError != null) return emailError;
    final normalized = _validator.normalizeEmail(email);
    final passwordError = _validator.password(password, email: normalized);
    if (passwordError != null) return passwordError;
    final confirmError = _validator.confirmPassword(password, confirmPassword);
    if (confirmError != null) return confirmError;
    if (_db.findAccount(normalized) != null) {
      return 'Ese correo ya está registrado';
    }

    final salt = _db.newSalt();
    await _db.saveAccount({
      'email': normalized,
      'fullName': _validator.normalizeName(fullName),
      'salt': salt,
      'passwordHash': _hasher.hash(password, salt),
    });
    _failures.remove(normalized);
    await _session.open(
      email: normalized,
      fullName: _validator.normalizeName(fullName),
    );
    return null;
  }

  Future<String?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final emailError = _validator.email(email);
    if (emailError != null) return emailError;
    if (password.isEmpty) return 'Escribe una contraseña';

    final normalized = _validator.normalizeEmail(email);
    if ((_failures[normalized] ?? 0) >= _maxAttempts) {
      return 'Demasiados intentos. Cierra la app y vuelve a abrirla.';
    }

    final account = _db.findAccount(normalized);
    final salt = account?['salt'] as String? ?? PasswordHasher.dummySalt;
    final actual = _hasher.hash(password, salt);
    final expected = account?['passwordHash'] as String? ??
        '0000000000000000000000000000000000000000000000000000000000000000';
    if (account == null || !_hasher.matches(actual, expected)) {
      _failures[normalized] = (_failures[normalized] ?? 0) + 1;
      return 'Correo o contraseña incorrectos';
    }

    _failures.remove(normalized);
    final fullName = account['fullName'] as String? ?? normalized;
    await _session.open(email: normalized, fullName: fullName);
    return null;
  }

  Future<void> signOut() => _session.close();
}
