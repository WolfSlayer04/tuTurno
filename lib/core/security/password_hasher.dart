import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Estira la contraseña con SHA-256 repetido y una sal por cuenta.
///
/// La contraseña en claro no se guarda. En producción este paso lo hace
/// Firebase Auth (scrypt) o un KDF como Argon2id en el servidor.
class PasswordHasher {
  static const iterations = 4000;

  /// Misma sal para cuentas que no existen, para no revelarlas por tiempo.
  static const dummySalt = 'tuturno-sal-fija-no-es-una-cuenta';

  String hash(String password, String salt) {
    var digest = sha256.convert(utf8.encode('$salt:$password'));
    for (var i = 1; i < iterations; i++) {
      digest = sha256.convert(digest.bytes);
    }
    return digest.toString();
  }

  bool matches(String actualHash, String expectedHash) {
    if (actualHash.length != expectedHash.length) return false;
    var diff = 0;
    for (var i = 0; i < actualHash.length; i++) {
      diff |= actualHash.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }
}
