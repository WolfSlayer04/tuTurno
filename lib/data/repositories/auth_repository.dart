import '../../models/app_user.dart';

/// Contrato de autenticación de la app (capa de dominio).
///
/// La UI y los ViewModels dependen **solo** de esta abstracción, nunca de
/// Firebase directamente, de modo que:
///  * los tests pueden usar un [FakeAuthRepository] sin tocar Firebase,
///  * el proveedor real puede cambiarse sin tocar la UI.
abstract class AuthRepository {
  /// Estado de sesión: emite el usuario actual y los cambios posteriores
  /// (login, logout, token refrescado). `null` = sin sesión.
  Stream<AppUser?> authStateChanges();

  /// Usuario con sesión activa en este momento, o `null`.
  AppUser? get currentUser;

  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AppUser> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
  });

  Future<AppUser> signInWithGoogle();

  /// Perfil del usuario en Firestore (`users/{uid}`) en tiempo real.
  ///
  /// Emite el documento guardado y cada vez que se edita desde cualquier
  /// dispositivo; `null` mientras no exista el documento.
  Stream<AppUser?> watchProfile(String uid);

  /// Guarda (fusionando) los datos editables del perfil: nombre, teléfono,
  /// colonia y foto. También los refleja en Firebase Auth.
  Future<void> updateProfile(AppUser user);

  /// Envía el correo de recuperación de contraseña.
  Future<void> sendPasswordReset({required String email});

  Future<void> signOut();
}
