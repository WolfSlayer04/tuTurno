import 'package:flutter/foundation.dart';

import '../data/repositories/restaurant_repository.dart';
import '../models/restaurant.dart';

/// Filtros compartidos de Inicio y Explorar, y las listas que dependen de ellos.
class DiscoveryViewModel extends ChangeNotifier {
  DiscoveryViewModel({required RestaurantRepository restaurants})
      : _restaurants = restaurants {
    _restaurants.addListener(notifyListeners);
  }

  final RestaurantRepository _restaurants;

  String? selectedCategory;
  String? selectedZone;
  String searchQuery = '';

  List<String> get zones => RestaurantRepository.zones;

  List<Restaurant> get nearbyRestaurants => _restaurants.filter(
        category: selectedCategory,
        zone: selectedZone,
        query: searchQuery,
      );

  List<Restaurant> get shortestWait => _restaurants.shortestWait;

  void setCategory(String? category) {
    selectedCategory = selectedCategory == category ? null : category;
    notifyListeners();
  }

  void setZone(String? zone) {
    selectedZone = zone == 'Todas' ? null : zone;
    notifyListeners();
  }

  void setSearch(String value) {
    searchQuery = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _restaurants.removeListener(notifyListeners);
    super.dispose();
  }
}
