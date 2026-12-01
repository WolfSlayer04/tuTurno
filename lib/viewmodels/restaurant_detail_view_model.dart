import 'package:flutter/foundation.dart';

import '../data/repositories/promotion_repository.dart';
import '../data/repositories/restaurant_repository.dart';
import '../data/repositories/turn_repository.dart';
import '../models/promotion.dart';
import '../models/restaurant.dart';

class RestaurantDetailViewModel extends ChangeNotifier {
  RestaurantDetailViewModel({
    required this.restaurantId,
    required RestaurantRepository restaurants,
    required PromotionRepository promotions,
    required TurnRepository turns,
  })  : _restaurants = restaurants,
        _promotions = promotions,
        _turns = turns {
    _restaurants.addListener(notifyListeners);
    _promotions.addListener(notifyListeners);
    _turns.addListener(notifyListeners);
  }

  final String restaurantId;
  final RestaurantRepository _restaurants;
  final PromotionRepository _promotions;
  final TurnRepository _turns;

  Restaurant? get restaurant => _restaurants.byId(restaurantId);

  List<Promotion> get promotions => _promotions.forRestaurant(restaurantId);

  bool get hasActiveTurn => _turns.activeTurn != null;

  @override
  void dispose() {
    _restaurants.removeListener(notifyListeners);
    _promotions.removeListener(notifyListeners);
    _turns.removeListener(notifyListeners);
    super.dispose();
  }
}
