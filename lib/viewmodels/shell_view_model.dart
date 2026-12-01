import 'package:flutter/foundation.dart';

import '../data/repositories/turn_repository.dart';
import '../models/turn.dart';

class ShellViewModel extends ChangeNotifier {
  ShellViewModel({required TurnRepository turns}) : _turns = turns {
    _turns.addListener(notifyListeners);
  }

  final TurnRepository _turns;
  int index = 0;

  bool get hasActiveTurn => _turns.activeTurn?.status.isActive ?? false;

  void setIndex(int value) {
    if (index == value) return;
    index = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _turns.removeListener(notifyListeners);
    super.dispose();
  }
}
