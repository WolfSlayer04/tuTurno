import 'package:flutter/foundation.dart';

import '../../models/app_notification.dart';
import '../mock_data.dart';

class NotificationRepository extends ChangeNotifier {
  List<AppNotification> _items = List<AppNotification>.from(MockData.notifications);

  List<AppNotification> get notifications => List.unmodifiable(_items);

  int get unreadCount => _items.where((n) => !n.isRead).length;

  void markAllRead() {
    _items = _items.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
  }

  void markRead(String id) {
    _items = _items
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    notifyListeners();
  }

  void add({
    required String title,
    required String body,
    required NotificationType type,
    required String icon,
  }) {
    _items = [
      AppNotification(
        id: 'n_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        body: body,
        time: DateTime.now(),
        type: type,
        isRead: false,
        icon: icon,
      ),
      ..._items,
    ];
    notifyListeners();
  }
}
