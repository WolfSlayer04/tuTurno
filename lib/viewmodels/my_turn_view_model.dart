import 'package:flutter/foundation.dart';

import '../data/repositories/promotion_repository.dart';
import '../data/repositories/turn_repository.dart';
import '../models/promotion.dart';
import '../models/turn.dart';
import 'shell_view_model.dart';

class MyTurnViewModel extends ChangeNotifier {
  MyTurnViewModel({
    required TurnRepository turns,
    required PromotionRepository promotions,
    required ShellViewModel shell,
  })  : _turns = turns,
        _promotions = promotions,
        _shell = shell {
    _turns.addListener(notifyListeners);
    _promotions.addListener(notifyListeners);
  }

  final TurnRepository _turns;
  final PromotionRepository _promotions;
  final ShellViewModel _shell;

  Turn? get turn => _turns.activeTurn;

  Promotion? get featuredPromotion => _promotions.featured;

  void cancel() => _turns.cancelActiveTurn();

  void simulate(TurnStatus status) => _turns.simulateStatus(status);

  void openHome() => _shell.setIndex(0);

  String formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  void dispose() {
    _turns.removeListener(notifyListeners);
    _promotions.removeListener(notifyListeners);
    super.dispose();
  }
}
