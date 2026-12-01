import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// Cliente HTTP mínimo: solo HTTPS, tiempo límite y JSON.
///
/// Protocolo: HTTP/1.1 sobre TLS. El cuerpo se interpreta como JSON.
/// Si el esquema no es https, la llamada ni siquiera sale del teléfono.
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const userAgent = 'TuTurno/1.0 (educativo)';

  Future<Map<String, dynamic>> getJson(
    Uri uri, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    if (uri.scheme != 'https') {
      throw const ApiException('Solo se permiten conexiones HTTPS');
    }

    final response = await _client.get(
      uri,
      headers: const {
        'Accept': 'application/json',
        'User-Agent': userAgent,
      },
    ).timeout(timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException('El servidor respondió ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const ApiException('La respuesta no es un objeto JSON');
    }
    return decoded.map((key, value) => MapEntry(key.toString(), value));
  }

  void close() => _client.close();
}
