import 'package:flutter/foundation.dart';

import '../../models/promotion.dart';
import '../mock_data.dart';

class PromotionRepository extends ChangeNotifier {
  final List<Promotion> _items = List<Promotion>.from(MockData.promotions);

  List<Promotion> get promotions => List.unmodifiable(_items);

  Promotion? get featured => _items.isEmpty ? null : _items.first;

  List<Promotion> forRestaurant(String restaurantId) {
    return _items.where((p) => p.restaurantId == restaurantId).toList();
  }
}
