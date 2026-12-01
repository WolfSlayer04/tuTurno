import 'package:flutter/foundation.dart';

import '../data/repositories/restaurant_repository.dart';
import '../data/repositories/turn_repository.dart';
import '../models/restaurant.dart';

class ConfirmTurnViewModel extends ChangeNotifier {
  ConfirmTurnViewModel({
    required this.restaurantId,
    required RestaurantRepository restaurants,
    required TurnRepository turns,
  })  : _restaurants = restaurants,
        _turns = turns {
    _restaurants.addListener(notifyListeners);
  }

  final String restaurantId;
  final RestaurantRepository _restaurants;
  final TurnRepository _turns;
  bool _disposed = false;

  int partySize = 2;
  bool loading = false;

  Restaurant? get restaurant => _restaurants.byId(restaurantId);

  void setPartySize(int value) {
    partySize = value;
    notifyListeners();
  }

  Future<bool> confirm() async {
    final current = restaurant;
    if (current == null) return false;
    loading = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (_disposed) return false;
    await _turns.joinQueue(restaurant: current, partySize: partySize);
    if (_disposed) return true;
    loading = false;
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    _restaurants.removeListener(notifyListeners);
    super.dispose();
  }
}
