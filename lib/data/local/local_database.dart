import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../models/turn.dart';

/// Almacén local con Hive. Funciona sin red (offline).
///
/// Hive es una base clave-valor en el dispositivo. No es MySQL (eso vive
/// en un servidor) ni Firestore (eso sincroniza en la nube). Aquí guarda
/// cuentas, la sesión y los turnos de cada correo.
class LocalDatabase {
  LocalDatabase._();

  static final instance = LocalDatabase._();

  static const _accounts = 'accounts';
  static const _session = 'session';
  static const _turns = 'turns';

  bool _ready = false;
  bool get isOpen => _ready;

  Box<dynamic>? _accountsBox;
  Box<dynamic>? _sessionBox;
  Box<dynamic>? _turnsBox;

  Future<void> open() async {
    if (_ready) return;
    await Hive.initFlutter();
    _accountsBox = await Hive.openBox<dynamic>(_accounts);
    _sessionBox = await Hive.openBox<dynamic>(_session);
    _turnsBox = await Hive.openBox<dynamic>(_turns);
    _ready = true;
  }

  int get accountCount => _accountsBox?.length ?? 0;

  Map<String, dynamic>? findAccount(String email) {
    final raw = _accountsBox?.get(email);
    return _asMap(raw);
  }

  Future<void> saveAccount(Map<String, dynamic> account) async {
    final email = account['email'];
    if (!_ready || email is! String) return;
    try {
      await _accountsBox?.put(email, account);
    } catch (error) {
      debugPrint('No se pudo guardar la cuenta: $error');
    }
  }

  Map<String, dynamic>? readSession() => _asMap(_sessionBox?.get('current'));

  Future<void> writeSession(Map<String, dynamic> session) async {
    if (!_ready) return;
    try {
      await _sessionBox?.put('current', session);
    } catch (error) {
      debugPrint('No se pudo guardar la sesión: $error');
    }
  }

  Future<void> clearSession() async {
    if (!_ready) return;
    await _sessionBox?.delete('current');
  }

  /// `null` si ese correo todavía no tiene turnos guardados.
  ({List<Turn> history, Turn? active})? readTurns(String email) {
    if (!_ready || email.isEmpty) return null;
    final raw = _asMap(_turnsBox?.get(email));
    if (raw == null) return null;
    final historyRaw = raw['history'];
    final history = <Turn>[];
    if (historyRaw is List) {
      for (final item in historyRaw) {
        final map = _asMap(item);
        if (map != null) history.add(Turn.fromJson(map));
      }
    }
    return (history: history, active: _turnOrNull(raw['active']));
  }

  Future<void> writeTurns({
    required String email,
    required List<Turn> history,
    required Turn? active,
  }) async {
    if (!_ready || email.isEmpty) return;
    try {
      await _turnsBox?.put(email, {
        'history': history.map((turn) => turn.toJson()).toList(),
        'active': active?.toJson(),
      });
    } catch (error) {
      debugPrint('No se pudo guardar el turno: $error');
    }
  }

  String newSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  String newToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Map<String, dynamic>? _asMap(dynamic raw) {
    if (raw is! Map) return null;
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }

  Turn? _turnOrNull(dynamic raw) {
    final map = _asMap(raw);
    if (map == null || map.isEmpty) return null;
    return Turn.fromJson(map);
  }
}
