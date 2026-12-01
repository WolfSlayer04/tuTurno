import 'package:flutter/foundation.dart';

import '../data/mock_data.dart';
import '../data/repositories/promotion_repository.dart';
import '../models/promotion.dart';

class PromotionsViewModel extends ChangeNotifier {
  PromotionsViewModel({required PromotionRepository promotions})
      : _promotions = promotions {
    _promotions.addListener(notifyListeners);
  }

  final PromotionRepository _promotions;
  String? category;

  List<String> get categories =>
      ['Todas', ...MockData.categories.map((c) => c.$1)];

  List<Promotion> get promotions {
    return _promotions.promotions.where((p) {
      if (category == null || category == 'Todas') return true;
      return p.category == category;
    }).toList();
  }

  void setCategory(String value) {
    category = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _promotions.removeListener(notifyListeners);
    super.dispose();
  }
}
