// Siembra el catálogo de Tu Turno en Cloud Firestore.
//
//   dart run tool/seed_catalog.dart
//
// Sube:
//   * restaurants/{id}  — los 59 restaurantes de RestaurantsCatalog
//   * promotions/{id}    — las promociones de MockData
//   * queues/{id}        — la fila inicial de cada restaurante
//
// Usa las credenciales guardadas por `firebase login` (scope `cloud-platform`,
// que da acceso administrativo a Firestore). Si el token está vencido el
// script ejecuta un comando de la CLI de Firebase para refrescarlo solo.
//
// Idempotente: puede ejecutarse tantas veces como se quiera; los documentos
// se reemplazan con PATCH (upsert).
import 'dart:convert';
import 'dart:io';

import 'package:tu_turno/data/mock_data.dart';
import 'package:tu_turno/data/restaurants_catalog.dart';
import 'package:tu_turno/models/queue_state.dart';

const projectId = 'tuturno-f6ea9';
const docRoot = 'projects/$projectId/databases/(default)/documents';
const apiBase = 'https://firestore.googleapis.com/v1/$docRoot';

Future<void> main() async {
  // Carga (y refresca si hace falta) el token en `_token`.
  await _loadToken();

  final restaurants = RestaurantsCatalog.all;
  final promotions = MockData.promotions;

  stdout.writeln('Sembrando $projectId');
  stdout.writeln('  restaurants: ${restaurants.length}');
  stdout.writeln('  promotions : ${promotions.length}');

  // 1. Catálogo de restaurantes.
  await _batchWrite([
    for (final r in restaurants) _write('restaurants/${r.id}', r.toMap()),
  ]);

  // 2. Promociones.
  await _batchWrite([
    for (final p in promotions) _write('promotions/${p.id}', p.toMap()),
  ]);

  // 3. Filas iniciales: una por restaurante, con la espera derivada del
  //    número de personas (QueueState.waitFor) para que todos los usuarios
  //    vean el mismo dato desde el primer arranque.
  await _batchWrite([
    for (final r in restaurants)
      _write(
        'queues/${r.id}',
        QueueState(
          restaurantId: r.id,
          peopleWaiting: r.peopleWaiting,
          waitMinutes: r.waitMinutes,
          queueStatus: r.queueStatus,
          updatedAt: DateTime.now().toUtc(),
        ).toMap(),
      ),
  ]);

  // 4. Limpia el documento de sondeo que se creó al validar permisos.
  await _delete('restaurants/__seed_probe');

  stdout.writeln('Listo. Verifica en la consola de Firebase:');
  stdout.writeln('  Firestore → collections → restaurants, promotions, queues');
}

// ------------------------------------------------------------ Firestore --

/// En el cuerpo, `Document.name` va como nombre de recurso (sin el prefijo
/// `https://firestore.googleapis.com/v1/`); solo se usa para la URL.
Map<String, Object?> _write(String path, Map<String, dynamic> data) => {
      'update': {
        'name': '$docRoot/$path',
        'fields': _encodeFields(data),
      },
    };

/// `documents:batchWrite` admite hasta 500 escrituras por petición.
Future<void> _batchWrite(List<Map<String, Object?>> writes) async {
  const chunkSize = 400;
  for (var i = 0; i < writes.length; i += chunkSize) {
    final chunk = writes.sublist(
      i,
      i + chunkSize > writes.length ? writes.length : i + chunkSize,
    );
    final response = await _post(
      '$apiBase:batchWrite',
      {'writes': chunk},
    );
    if (response.containsKey('writeResults')) {
      stdout.write('.');
    } else {
      stderr.writeln('\nRespuesta inesperada: ${jsonEncode(response)}');
      exitCode = 1;
    }
  }
  stdout.writeln(' ok (${writes.length})');
}

Future<void> _delete(String path) async {
  final uri = Uri.parse('$apiBase/$path');
  final client = HttpClient();
  try {
    final request = await client.deleteUrl(uri);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
    final response = await request.close();
    // 200 = borrado, 404 = ya no existía: ambos están bien.
    if (response.statusCode != 200 && response.statusCode != 404) {
      stderr.writeln('Aviso: no se pudo borrar $path (${response.statusCode})');
    }
  } finally {
    client.close(force: true);
  }
}

Future<Map<String, Object?>> _post(String url, Object body) async {
  final client = HttpClient();
  try {
    final request = await client.postUrl(Uri.parse(url));
    request.headers
      ..set(HttpHeaders.authorizationHeader, 'Bearer $_token')
      ..contentType = ContentType('application', 'json', charset: 'utf-8');
    request.write(jsonEncode(body));
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    if (response.statusCode >= 400) {
      stderr.writeln('\nHTTP ${response.statusCode}: $text');
      exit(1);
    }
    return jsonDecode(text) as Map<String, Object?>;
  } finally {
    client.close(force: true);
  }
}

// ------------------------------------------------------------- encoder --

Map<String, Object?> _encodeFields(Map<String, dynamic> data) => {
      for (final entry in data.entries) entry.key: _encodeValue(entry.value),
    };

/// Convierte un valor Dart al formato de valores de la API REST de Firestore.
Map<String, Object?> _encodeValue(Object? value) {
  if (value == null) return {'nullValue': null};
  if (value is bool) return {'booleanValue': value};
  if (value is int) return {'integerValue': value.toString()};
  if (value is double) return {'doubleValue': value};
  if (value is String) return {'stringValue': value};
  if (value is List) {
    return {
      'arrayValue': {
        'values': [for (final item in value) _encodeValue(item)],
      },
    };
  }
  if (value is Map) {
    final fields = value.map(
      (key, val) => MapEntry('$key', val),
    );
    return {
      'mapValue': {'fields': _encodeFields(fields)},
    };
  }
  throw UnsupportedError('Valor no soportado: ${value.runtimeType}');
}

// ---------------------------------------------------------- credenciales --

String _token = '';

Future<String> _loadToken() async {
  final config = File(_configPath());
  if (!config.existsSync()) {
    stderr.writeln('No encontré las credenciales de Firebase en:');
    stderr.writeln('  ${config.path}');
    stderr.writeln('Ejecuta primero:  firebase login');
    exit(1);
  }

  var json = jsonDecode(await config.readAsString()) as Map<String, dynamic>;
  var tokens = json['tokens'] as Map<String, dynamic>? ?? {};

  final expiry = int.tryParse('${tokens['expires_at']}') ?? 0;
  final now = DateTime.now().millisecondsSinceEpoch;

  if (expiry <= now || (tokens['access_token'] ?? '').isEmpty) {
    stdout.writeln('Token vencido: refrescando con la CLI de Firebase...');
    final refresh = await Process.run('firebase', ['projects:list', '--json']);
    if (refresh.exitCode != 0) {
      stderr.writeln('No se pudo refrescar el token. Ejecuta a mano:');
      stderr.writeln('  firebase login');
      stderr.writeln('${refresh.stderr}');
      exit(1);
    }
    json = jsonDecode(await config.readAsString()) as Map<String, dynamic>;
    tokens = json['tokens'] as Map<String, dynamic>? ?? {};
  }

  _token = '${tokens['access_token']}';
  if (_token.isEmpty || _token == 'null') {
    stderr.writeln('No hay token de acceso disponible. Ejecuta: firebase login');
    exit(1);
  }
  return _token;
}

String _configPath() {
  final home = Platform.environment['USERPROFILE'] ??
      Platform.environment['HOME'] ??
      '.';
  return '$home/.config/configstore/firebase-tools.json';
}
