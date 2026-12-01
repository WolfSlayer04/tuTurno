import 'package:flutter/foundation.dart';

import '../data/repositories/notification_repository.dart';
import '../models/app_notification.dart';

class NotificationsViewModel extends ChangeNotifier {
  NotificationsViewModel({required NotificationRepository notifications})
      : _notifications = notifications {
    _notifications.addListener(notifyListeners);
  }

  static const filters = ['Todas', 'Turnos', 'Promociones'];

  final NotificationRepository _notifications;
  String filter = 'Todas';

  List<AppNotification> get items {
    return _notifications.notifications.where((n) {
      if (filter == 'Turnos') return n.type == NotificationType.turn;
      if (filter == 'Promociones') return n.type == NotificationType.promotion;
      return true;
    }).toList();
  }

  void setFilter(String value) {
    filter = value;
    notifyListeners();
  }

  void markAllRead() => _notifications.markAllRead();

  void markRead(String id) => _notifications.markRead(id);

  @override
  void dispose() {
    _notifications.removeListener(notifyListeners);
    super.dispose();
  }
}
