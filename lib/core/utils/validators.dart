/// Validación de entradas de usuario (lado cliente).
///
/// Reglas alineadas con las políticas de Firebase Authentication y con las
/// recomendaciones OWASP de saneamiento de entrada:
///  * formato de correo estricto,
///  * longitud mínima de contraseña,
///  * verificación de confirmación de contraseña.
class Validators {
  Validators._();

  static final RegExp _email = RegExp(
    r"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$",
  );

  static final RegExp _hasLetter = RegExp(r'[A-Za-z]');
  static final RegExp _hasDigit = RegExp(r'[0-9]');

  /// Mínimo exigido por la política de la app (Firebase acepta desde 6).
  static const int minPasswordLength = 8;

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Ingresa tu correo electrónico';
    if (!_email.hasMatch(v)) return 'El formato del correo no es válido';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Ingresa tu contraseña';
    if (v.length < minPasswordLength) {
      return 'Mínimo $minPasswordLength caracteres';
    }
    if (!_hasLetter.hasMatch(v) || !_hasDigit.hasMatch(v)) {
      return 'Debe incluir letras y números';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) return 'Confirma tu contraseña';
    if (value != password) return 'Las contraseñas no coinciden';
    return null;
  }

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Ingresa tu nombre completo';
    if (v.length < 3) return 'El nombre es demasiado corto';
    if (v.split(' ').length < 2) return 'Incluye nombre y apellido';
    return null;
  }

  static String? required(String? value, [String message = 'Campo obligatorio']) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  /// Teléfono opcional: 10 a 15 dígitos (acepta espacios, `+` y guiones).
  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null; // campo opcional
    final digits = v.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 15) {
      return 'Ingresa un teléfono válido (10 a 15 dígitos)';
    }
    return null;
  }

  /// URL de la foto de perfil: opcional, pero si viene debe ser http(s).
  static String? photoUrl(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null; // campo opcional
    final uri = Uri.tryParse(v);
    if (uri == null ||
        !uri.isAbsolute ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return 'Debe ser una URL http(s), por ejemplo https://…';
    }
    return null;
  }
}
