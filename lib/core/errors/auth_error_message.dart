import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:google_sign_in/google_sign_in.dart'
    show GoogleSignInException, GoogleSignInExceptionCode;

/// Traduce los códigos de error de Firebase Auth / Google Sign-In a mensajes
/// de usuario en español.
///
/// No se exponen detalles internos (OWASP M10: evitar filtrar información
/// sensible en los mensajes de error).
class AuthErrorMessage {
  AuthErrorMessage._();

  static String fromException(Object error) {
    if (error is FirebaseAuthException) return fromCode(error.code);
    if (error is GoogleSignInException) {
      switch (error.code) {
        case GoogleSignInExceptionCode.canceled:
        case GoogleSignInExceptionCode.interrupted:
          return 'Inicio de sesión con Google cancelado';
        case GoogleSignInExceptionCode.uiUnavailable:
          return 'No se pudo mostrar el diálogo de Google. Revisa tu conexión';
        default:
          return 'No se pudo iniciar sesión con Google. Intenta de nuevo';
      }
    }
    return 'Ocurrió un problema inesperado. Intenta de nuevo';
  }

  static String fromCode(String code) {
    switch (code) {
      case 'invalid-email':
        return 'El formato del correo no es válido';
      case 'user-disabled':
        return 'Esta cuenta está deshabilitada';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-verification-code':
        return 'Correo o contraseña incorrectos';
      case 'email-already-in-use':
        return 'Ya existe una cuenta con ese correo';
      case 'weak-password':
        return 'La contraseña es muy débil: usa 8 caracteres con letras y números';
      case 'requires-recent-login':
        return 'Por seguridad, vuelve a iniciar sesión para continuar';
      case 'operation-not-allowed':
        return 'Método de acceso no habilitado: actívalo en Firebase '
            '→ Authentication → Sign-in method';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera unos minutos y vuelve a intentar';
      case 'network-request-failed':
        return 'Sin conexión a Internet. Revisa tu red';
      case 'quota-exceeded':
        return 'Se superó el límite de peticiones. Intenta más tarde';
      case 'account-exists-with-different-credential':
        return 'Ya existe una cuenta con ese correo usando otro método de acceso';
      default:
        return 'No se pudo completar la operación. Intenta de nuevo';
    }
  }
}
