import 'dart:async';

import '../../models/app_notification.dart';
import '../../models/turn.dart';
import '../mock_data.dart';
import 'turn_repository.dart';

/// Implementación en memoria de [TurnRepository].
///
/// Es el repositorio por defecto cuando no hay sesión ni Firebase: arranca
/// con los mismos datos de demostración que la app usaba en estático, de
/// modo que las pruebas y el modo invitado se comportan igual que antes.
class InMemoryTurnRepository implements TurnRepository {
  InMemoryTurnRepository({
    Turn? activeTurn,
    List<Turn>? history,
    List<AppNotification>? notifications,
  })  : _activeTurn = activeTurn,
        _history = List<Turn>.from(history ?? MockData.history),
        _notifications =
            List<AppNotification>.from(notifications ?? MockData.notifications);

  Turn? _activeTurn;
  List<Turn> _history;
  List<AppNotification> _notifications;

  final _activeController = StreamController<Turn?>.broadcast();
  final _historyController = StreamController<List<Turn>>.broadcast();
  final _notificationsController =
      StreamController<List<AppNotification>>.broadcast();

  Turn? get activeTurn => _activeTurn;
  List<Turn> get history => List.unmodifiable(_history);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  @override
  Stream<Turn?> watchActiveTurn(String uid) async* {
    yield _activeTurn;
    yield* _activeController.stream;
  }

  @override
  Stream<List<Turn>> watchHistory(String uid) async* {
    yield List.unmodifiable(_history);
    yield* _historyController.stream;
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String uid) async* {
    yield List.unmodifiable(_notifications);
    yield* _notificationsController.stream;
  }

  @override
  Future<void> saveActiveTurn(String uid, Turn turn) async {
    _activeTurn = turn;
    _activeController.add(_activeTurn);
  }

  @override
  Future<void> clearActiveTurn(String uid) async {
    _activeTurn = null;
    _activeController.add(null);
  }

  @override
  Future<void> saveToHistory(String uid, Turn turn) async {
    _history = [turn, ..._history.where((t) => t.id != turn.id)];
    _historyController.add(List.unmodifiable(_history));
  }

  @override
  Future<void> saveNotification(
    String uid,
    AppNotification notification,
  ) async {
    _notifications = [notification, ..._notifications];
    _notificationsController.add(List.unmodifiable(_notifications));
  }

  @override
  Future<void> markNotificationRead(String uid, String id) async {
    _notifications = _notifications
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    _notificationsController.add(List.unmodifiable(_notifications));
  }

  @override
  Future<void> markAllNotificationsRead(String uid) async {
    _notifications =
        _notifications.map((n) => n.copyWith(isRead: true)).toList();
    _notificationsController.add(List.unmodifiable(_notifications));
  }

  void dispose() {
    _activeController.close();
    _historyController.close();
    _notificationsController.close();
  }
}
