import 'package:flutter_test/flutter_test.dart';
import 'package:tu_turno/data/repositories/in_memory_turn_repository.dart';
import 'package:tu_turno/models/app_notification.dart';
import 'package:tu_turno/models/turn.dart';

Turn _turn(String id, {TurnStatus status = TurnStatus.waiting}) => Turn(
      id: id,
      restaurantId: 'r12',
      restaurantName: 'Flamante Burgers',
      restaurantImage: '',
      restaurantAddress: 'Calle 47',
      turnNumber: '#001',
      partySize: 2,
      position: 4,
      totalInQueue: 10,
      estimatedMinutes: 20,
      status: status,
      joinedAt: DateTime(2026, 12, 1, 10),
      lastUpdated: DateTime(2026, 12, 1, 10),
      latitude: 20.97,
      longitude: -89.62,
    );

void main() {
  late InMemoryTurnRepository repo;

  setUp(() => repo = InMemoryTurnRepository());
  tearDown(() => repo.dispose());

  group('InMemoryTurnRepository', () {
    test('arranca con los datos de demostración', () async {
      expect(await repo.watchHistory('u').first, isNotEmpty);
      expect(await repo.watchNotifications('u').first, isNotEmpty);
      expect(await repo.watchActiveTurn('u').first, isNull);
    });

    test('watchActiveTurn emite al guardar y al limpiar', () async {
      final events = <Turn?>[];
      final sub = repo.watchActiveTurn('u').listen(events.add);
      // Deja que el `async*` emita el valor inicial (null) y se suscriba al
      // controlador antes de escribir.
      await Future<void>.delayed(Duration.zero);

      await repo.saveActiveTurn('u', _turn('t1'));
      await Future<void>.delayed(Duration.zero);
      expect(events.last?.id, 't1');

      await repo.clearActiveTurn('u');
      await Future<void>.delayed(Duration.zero);
      expect(events.last, isNull);
      expect(events.first, isNull);

      await sub.cancel();
    });

    test('saveToHistory agrega y no duplica', () async {
      await repo.saveToHistory('u', _turn('h1'));
      await repo.saveToHistory('u', _turn('h1'));

      final history = await repo.watchHistory('u').first;
      expect(history.where((t) => t.id == 'h1').length, 1);
    });

    test('notificaciones: agregar, marcar una y marcar todas', () async {
      final n1 = AppNotification(
        id: 'a',
        title: 'uno',
        body: '',
        time: DateTime(2026, 12, 1),
        type: NotificationType.turn,
        isRead: false,
        icon: 'x',
      );
      final n2 = n1.copyWith(isRead: true);

      await repo.saveNotification('u', AppNotification(
        id: 'b',
        title: 'dos',
        body: '',
        time: DateTime(2026, 12, 1),
        type: NotificationType.system,
        isRead: false,
        icon: 'y',
      ));
      await repo.saveNotification('u', n1);
      await repo.markNotificationRead('u', n1.id);

      var list = await repo.watchNotifications('u').first;
      expect(list.firstWhere((n) => n.id == 'a').isRead, isTrue);
      expect(list.any((n) => n.id == 'b'), isTrue);

      await repo.markAllNotificationsRead('u');
      list = await repo.watchNotifications('u').first;
      expect(list.every((n) => n.isRead), isTrue);
      // copyWith no muta el original (inmutabilidad del modelo).
      expect(n2.isRead, isTrue);
      expect(n1.isRead, isFalse);
    });
  });
}
