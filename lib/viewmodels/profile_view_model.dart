import 'package:flutter/foundation.dart';

import '../data/repositories/session_repository.dart';
import '../data/repositories/turn_repository.dart';
import '../services/auth_service.dart';
import 'shell_view_model.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required SessionRepository session,
    required TurnRepository turns,
    required ShellViewModel shell,
    required AuthService auth,
  })  : _session = session,
        _turns = turns,
        _shell = shell,
        _auth = auth {
    _session.addListener(notifyListeners);
    _turns.addListener(notifyListeners);
  }

  final SessionRepository _session;
  final TurnRepository _turns;
  final ShellViewModel _shell;
  final AuthService _auth;

  String get userName => _session.userName;
  String get userFullName => _session.userFullName;
  String get userEmail => _session.userEmail;
  String get location => _session.location;
  bool get hasActiveTurn => _turns.activeTurn != null;
  int get historyCount => _turns.history.length;

  String get activeTurnSubtitle =>
      hasActiveTurn ? '1 turno en curso' : 'Sin turnos activos';

  String get historySubtitle => '$historyCount visitas registradas';

  void openMyTurn() => _shell.setIndex(2);

  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _session.removeListener(notifyListeners);
    _turns.removeListener(notifyListeners);
    super.dispose();
  }
}
