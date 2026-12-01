/// Valida lo que escribe la persona antes de tocar la sesión o la red.
class InputValidator {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  String? email(String raw) {
    final value = raw.trim().toLowerCase();
    if (value.isEmpty) return 'Escribe tu correo';
    if (value.length > 80 || !_email.hasMatch(value)) {
      return 'Escribe un correo válido';
    }
    return null;
  }

  String? personName(String raw) {
    final value = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (value.length < 2) return 'Escribe tu nombre';
    if (value.length > 60) return 'El nombre es demasiado largo';
    if (RegExp(r'[<>]').hasMatch(value)) return 'El nombre tiene caracteres no permitidos';
    return null;
  }

  String? password(String raw, {String? email}) {
    if (raw.isEmpty) return 'Escribe una contraseña';
    if (raw.length < 8) return 'Usa al menos 8 caracteres';
    if (raw.length > 72) return 'Máximo 72 caracteres';
    if (!RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñ]').hasMatch(raw) || !RegExp(r'\d').hasMatch(raw)) {
      return 'Incluye al menos una letra y un número';
    }
    if (email != null && raw.toLowerCase() == email.trim().toLowerCase()) {
      return 'La contraseña no puede ser el correo';
    }
    return null;
  }

  String? confirmPassword(String password, String confirm) {
    if (password != confirm) return 'Las contraseñas no coinciden';
    return null;
  }

  String normalizeEmail(String raw) => raw.trim().toLowerCase();

  String normalizeName(String raw) => raw.trim().replaceAll(RegExp(r'\s+'), ' ');
}
