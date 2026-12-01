import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../models/restaurant.dart';
import '../mock_data.dart';

class RestaurantRepository extends ChangeNotifier {
  RestaurantRepository() {
    _timer = Timer.periodic(const Duration(seconds: 12), (_) => _fluctuate());
  }

  static const zones = [
    'Todas',
    'Centro',
    'Montejo',
    'Altabrisa',
    'García Ginerés',
    'Norte',
    'Sur',
  ];

  final _random = Random();
  late final Timer _timer;
  List<Restaurant> _restaurants = List<Restaurant>.from(MockData.restaurants);

  List<Restaurant> get restaurants => List.unmodifiable(_restaurants);

  Restaurant? byId(String id) {
    for (final restaurant in _restaurants) {
      if (restaurant.id == id) return restaurant;
    }
    return null;
  }

  List<Restaurant> filter({
    String? category,
    String? zone,
    String query = '',
  }) {
    var list = _restaurants.toList();
    if (category != null) {
      list = list.where((r) => r.category == category).toList();
    }
    if (zone != null && zone != 'Todas') {
      final normalized = zone.toLowerCase();
      list = list.where((r) => _matchesZone(r, normalized)).toList();
    }
    if (query.trim().isNotEmpty) {
      final q = query.toLowerCase();
      list = list
          .where(
            (r) =>
                r.name.toLowerCase().contains(q) ||
                r.category.toLowerCase().contains(q) ||
                r.subcategory.toLowerCase().contains(q) ||
                r.location.toLowerCase().contains(q) ||
                r.tags.any((t) => t.toLowerCase().contains(q)),
          )
          .toList();
    }
    list.sort(
      (a, b) => _haversine(a.latitude, a.longitude)
          .compareTo(_haversine(b.latitude, b.longitude)),
    );
    return list;
  }

  List<Restaurant> get shortestWait {
    final list = List<Restaurant>.from(_restaurants)
      ..sort((a, b) => a.waitMinutes.compareTo(b.waitMinutes));
    return list.take(6).toList();
  }

  bool _matchesZone(Restaurant restaurant, String zone) {
    final loc = restaurant.location.toLowerCase();
    if (zone == 'centro') {
      return loc.contains('centro') ||
          loc.contains('santa luc') ||
          loc.contains('santa ana') ||
          loc.contains('plaza grande') ||
          loc.contains('calle 47');
    }
    if (zone == 'montejo') {
      return loc.contains('montejo') || loc.contains('itzimná');
    }
    if (zone == 'norte') {
      return loc.contains('norte') ||
          loc.contains('francisco de montejo') ||
          loc.contains('plaza américas');
    }
    return loc.contains(zone);
  }

  double _haversine(double lat, double lng) {
    const earth = 6371000.0;
    final p1 = MockData.userLatitude * 0.017453292519943295;
    final p2 = lat * 0.017453292519943295;
    final dp = (lat - MockData.userLatitude) * 0.017453292519943295;
    final dl = (lng - MockData.userLongitude) * 0.017453292519943295;
    final a = sin(dp / 2) * sin(dp / 2) +
        cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2);
    return 2 * earth * asin(sqrt(a));
  }

  void _fluctuate() {
    _restaurants = _restaurants.map((r) {
      if (r.queueStatus == QueueStatus.closed) return r;
      final waitDelta = _random.nextInt(5) - 2;
      final peopleDelta = _random.nextInt(3) - 1;
      final wait = max(5, r.waitMinutes + waitDelta);
      final people = max(1, r.peopleWaiting + peopleDelta);
      final status = wait > 40 ? QueueStatus.busy : QueueStatus.open;
      return r.copyWith(
        waitMinutes: wait,
        peopleWaiting: people,
        queueStatus: status,
      );
    }).toList();
    notifyListeners();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
