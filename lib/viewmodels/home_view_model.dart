import 'package:flutter/foundation.dart';

import '../data/mock_data.dart';
import '../data/repositories/notification_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/turn_repository.dart';
import '../models/restaurant.dart';
import '../models/turn.dart';
import 'discovery_view_model.dart';
import 'shell_view_model.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required SessionRepository session,
    required NotificationRepository notifications,
    required DiscoveryViewModel discovery,
    required TurnRepository turns,
    required ShellViewModel shell,
  })  : _session = session,
        _notifications = notifications,
        _discovery = discovery,
        _turns = turns,
        _shell = shell {
    _session.addListener(notifyListeners);
    _notifications.addListener(notifyListeners);
    _discovery.addListener(notifyListeners);
    _turns.addListener(notifyListeners);
  }

  final SessionRepository _session;
  final NotificationRepository _notifications;
  final DiscoveryViewModel _discovery;
  final TurnRepository _turns;
  final ShellViewModel _shell;

  String get userName => _session.userName;
  String get location => _session.location;
  int get unreadCount => _notifications.unreadCount;
  String? get selectedCategory => _discovery.selectedCategory;
  List<(String, String)> get categories => MockData.categories;
  List<Restaurant> get nearbyRestaurants => _discovery.nearbyRestaurants;
  List<Restaurant> get shortestWait => _discovery.shortestWait;
  Turn? get activeTurn => _turns.activeTurn;

  void setSearch(String value) => _discovery.setSearch(value);

  void setCategory(String? category) => _discovery.setCategory(category);

  void openExplore() => _shell.setIndex(1);

  void openMyTurn() => _shell.setIndex(2);

  @override
  void dispose() {
    _session.removeListener(notifyListeners);
    _notifications.removeListener(notifyListeners);
    _discovery.removeListener(notifyListeners);
    _turns.removeListener(notifyListeners);
    super.dispose();
  }
}
