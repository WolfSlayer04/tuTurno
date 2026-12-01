import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../data/mock_data.dart';
import '../models/restaurant.dart';
import 'discovery_view_model.dart';

class ExploreViewModel extends ChangeNotifier {
  ExploreViewModel({required DiscoveryViewModel discovery})
      : _discovery = discovery {
    _discovery.addListener(_onDiscovery);
  }

  final DiscoveryViewModel _discovery;

  String? selectedId;
  bool listExpanded = false;

  LatLng get userLocation =>
      const LatLng(MockData.userLatitude, MockData.userLongitude);

  List<Restaurant> get restaurants => _discovery.nearbyRestaurants;

  List<String> get zones => _discovery.zones;

  String get activeZone => _discovery.selectedZone ?? 'Todas';

  Restaurant? get selected {
    final list = restaurants;
    if (list.isEmpty) return null;
    for (final restaurant in list) {
      if (restaurant.id == selectedId) return restaurant;
    }
    return list.first;
  }

  String? get highlightedId => selectedId ?? selected?.id;

  void setSearch(String value) => _discovery.setSearch(value);

  void setZone(String zone) => _discovery.setZone(zone);

  void selectRestaurant(String id) {
    selectedId = id;
    notifyListeners();
  }

  void clearSelection() {
    selectedId = null;
    notifyListeners();
  }

  void toggleList() {
    listExpanded = !listExpanded;
    notifyListeners();
  }

  void _onDiscovery() {
    final list = restaurants;
    if (selectedId != null && list.every((r) => r.id != selectedId)) {
      selectedId = list.isEmpty ? null : list.first.id;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _discovery.removeListener(_onDiscovery);
    super.dispose();
  }
}
