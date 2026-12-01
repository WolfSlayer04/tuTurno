import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../models/app_notification.dart';
import '../../models/restaurant.dart';
import '../../models/turn.dart';
import '../local/local_database.dart';
import '../mock_data.dart';
import 'notification_repository.dart';
import 'session_repository.dart';

class TurnRepository extends ChangeNotifier {
  TurnRepository({
    required NotificationRepository notifications,
    required SessionRepository session,
    LocalDatabase? database,
  })  : _notifications = notifications,
        _session = session,
        _db = database ?? LocalDatabase.instance {
    _reload();
    _session.addListener(_onSession);
  }

  final NotificationRepository _notifications;
  final SessionRepository _session;
  final LocalDatabase _db;
  final _random = Random();

  Turn? activeTurn;
  List<Turn> history = List<Turn>.from(MockData.history);
  Timer? _queueTimer;

  void _onSession() {
    _reload();
    notifyListeners();
  }

  void _reload() {
    _queueTimer?.cancel();
    final stored = _db.readTurns(_session.userEmail);
    if (stored == null) {
      history = List<Turn>.from(MockData.history);
      activeTurn = null;
      return;
    }
    history = stored.history;
    activeTurn = stored.active;
    if (activeTurn != null && activeTurn!.status.isActive) {
      _startTurnSimulation();
    }
  }

  void _commit() {
    final email = _session.userEmail;
    if (_session.isAuthenticated && email.isNotEmpty) {
      unawaited(_db.writeTurns(email: email, history: history, active: activeTurn));
    }
    notifyListeners();
  }

  Future<void> joinQueue({
    required Restaurant restaurant,
    required int partySize,
  }) async {
    final now = DateTime.now();
    final turnNumber = '#${(20 + _random.nextInt(30)).toString().padLeft(3, '0')}';
    final position = max(3, restaurant.peopleWaiting - _random.nextInt(3));

    activeTurn = Turn(
      id: 't_${now.millisecondsSinceEpoch}',
      restaurantId: restaurant.id,
      restaurantName: restaurant.name,
      restaurantImage: restaurant.imageUrl,
      restaurantAddress: restaurant.location,
      turnNumber: turnNumber,
      partySize: partySize,
      position: position,
      totalInQueue: restaurant.peopleWaiting + 1,
      estimatedMinutes: restaurant.waitMinutes,
      status: TurnStatus.waiting,
      joinedAt: now,
      lastUpdated: now,
      latitude: restaurant.latitude,
      longitude: restaurant.longitude,
    );

    _notifications.add(
      title: 'Te uniste a la fila',
      body:
          'Tu turno es $turnNumber en ${restaurant.name}. Posición $position de ${restaurant.peopleWaiting + 1}.',
      type: NotificationType.turn,
      icon: 'confirmation_number',
    );

    _startTurnSimulation();
    _commit();
  }

  void cancelActiveTurn() {
    if (activeTurn == null) return;
    final cancelled = activeTurn!.copyWith(
      status: TurnStatus.cancelled,
      lastUpdated: DateTime.now(),
      waitDurationMinutes:
          DateTime.now().difference(activeTurn!.joinedAt).inMinutes,
    );
    history = [cancelled, ...history];
    activeTurn = null;
    _queueTimer?.cancel();

    _notifications.add(
      title: 'Turno cancelado',
      body: 'Cancelaste tu turno en ${cancelled.restaurantName}.',
      type: NotificationType.system,
      icon: 'cancel',
    );
    _commit();
  }

  void simulateStatus(TurnStatus status) {
    if (activeTurn == null) return;
    activeTurn = activeTurn!.copyWith(
      status: status,
      lastUpdated: DateTime.now(),
      estimatedMinutes: status == TurnStatus.called ? 0 : activeTurn!.estimatedMinutes,
      position: status == TurnStatus.called ? 1 : activeTurn!.position,
    );

    if (status == TurnStatus.attended || status == TurnStatus.noShow) {
      final done = activeTurn!.copyWith(
        waitDurationMinutes:
            DateTime.now().difference(activeTurn!.joinedAt).inMinutes,
      );
      history = [done, ...history];
      activeTurn = null;
      _queueTimer?.cancel();
    }

    _commit();
  }

  void _startTurnSimulation() {
    _queueTimer?.cancel();
    _queueTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (activeTurn == null || !activeTurn!.status.isActive) {
        _queueTimer?.cancel();
        return;
      }

      var turn = activeTurn!;
      var position = turn.position;
      var total = turn.totalInQueue;
      var minutes = turn.estimatedMinutes;
      var status = turn.status;

      if (position > 1 && _random.nextBool()) {
        position -= 1;
        total = max(position, total - 1);
        minutes = max(3, minutes - (3 + _random.nextInt(5)));
      } else {
        final delta = _random.nextInt(3) - 1;
        minutes = max(2, minutes + delta);
      }

      if (position <= 3 && status == TurnStatus.waiting) {
        status = TurnStatus.upcoming;
        _notifications.add(
          title: '¡Prepárate!',
          body: 'Tu turno está próximo. Tiempo estimado: $minutes minutos',
          type: NotificationType.turn,
          icon: 'notifications_active',
        );
      } else if (position == 1 && status == TurnStatus.upcoming) {
        status = TurnStatus.called;
        minutes = 0;
        _notifications.add(
          title: '¡Ya puedes pasar!',
          body: 'El restaurante está listo para recibirte',
          type: NotificationType.turn,
          icon: 'check_circle',
        );
      } else if (position < turn.position) {
        _notifications.add(
          title: '¡Tu turno está avanzando!',
          body: 'Ahora estás en la posición $position de $total',
          type: NotificationType.turn,
          icon: 'trending_up',
        );
      }

      activeTurn = turn.copyWith(
        position: position,
        totalInQueue: total,
        estimatedMinutes: minutes,
        status: status,
        lastUpdated: DateTime.now(),
      );
      _commit();
    });
  }

  @override
  void dispose() {
    _queueTimer?.cancel();
    _session.removeListener(_onSession);
    super.dispose();
  }
}
