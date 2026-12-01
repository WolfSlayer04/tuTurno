import 'package:flutter/foundation.dart';

import '../data/repositories/turn_repository.dart';
import '../models/turn.dart';

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel({required TurnRepository turns}) : _turns = turns {
    _turns.addListener(notifyListeners);
  }

  static const filters = ['Todos', 'Atendidos', 'Cancelados'];
  static const _months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  final TurnRepository _turns;
  String filter = 'Todos';

  List<Turn> get items {
    return _turns.history.where((t) {
      if (filter == 'Atendidos') return t.status == TurnStatus.attended;
      if (filter == 'Cancelados') {
        return t.status == TurnStatus.cancelled || t.status == TurnStatus.noShow;
      }
      return true;
    }).toList();
  }

  void setFilter(String value) {
    filter = value;
    notifyListeners();
  }

  String formatDate(DateTime dt) {
    return '${dt.day} ${_months[dt.month - 1]} ${dt.year}';
  }

  @override
  void dispose() {
    _turns.removeListener(notifyListeners);
    super.dispose();
  }
}
