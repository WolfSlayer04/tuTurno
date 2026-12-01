import 'package:flutter/foundation.dart';

import '../data/local/local_database.dart';
import '../data/repositories/session_repository.dart';

class ArchitectureViewModel extends ChangeNotifier {
  ArchitectureViewModel({
    required LocalDatabase database,
    required SessionRepository session,
  })  : _database = database,
        _session = session {
    _session.addListener(notifyListeners);
  }

  final LocalDatabase _database;
  final SessionRepository _session;

  bool get hiveOpen => _database.isOpen;
  int get accounts => _database.accountCount;
  bool get sessionActive => _session.isAuthenticated;
  String get sessionEmail => _session.isAuthenticated ? _session.userEmail : 'sin sesión';

  @override
  void dispose() {
    _session.removeListener(notifyListeners);
    super.dispose();
  }
}
