import 'package:flutter/foundation.dart';

import '../local/local_database.dart';
import '../mock_data.dart';

class SessionRepository extends ChangeNotifier {
  SessionRepository({LocalDatabase? database})
      : _db = database ?? LocalDatabase.instance {
    final saved = _db.readSession();
    if (saved != null && saved['email'] is String) {
      _email = saved['email'] as String;
      _fullName = saved['fullName'] as String? ?? _email;
      _name = saved['userName'] as String? ?? _firstName(_fullName);
      _token = saved['token'] as String?;
      _authenticated = _token != null && _token!.isNotEmpty;
    }
  }

  final LocalDatabase _db;

  bool _authenticated = false;
  String _name = '';
  String _fullName = '';
  String _email = '';
  String? _token;

  bool get isAuthenticated => _authenticated;
  String get userName => _name.isEmpty ? 'Invitado' : _name;
  String get userFullName => _fullName.isEmpty ? 'Sin sesión' : _fullName;
  String get userEmail => _email;
  String get location => MockData.location;
  String? get sessionToken => _token;

  double get latitude => MockData.userLatitude;
  double get longitude => MockData.userLongitude;

  Future<void> open({
    required String email,
    required String fullName,
  }) async {
    final token = _db.newToken();
    _email = email;
    _fullName = fullName;
    _name = _firstName(fullName);
    _token = token;
    _authenticated = true;
    await _db.writeSession({
      'email': _email,
      'fullName': _fullName,
      'userName': _name,
      'token': token,
    });
    notifyListeners();
  }

  Future<void> close() async {
    _authenticated = false;
    _name = '';
    _fullName = '';
    _email = '';
    _token = null;
    await _db.clearSession();
    notifyListeners();
  }

  String _firstName(String fullName) {
    final parts = fullName.trim().split(' ');
    if (parts.isEmpty || parts.first.isEmpty) return 'Invitado';
    final word = parts.first;
    return word[0].toUpperCase() + (word.length > 1 ? word.substring(1) : '');
  }
}
