import 'package:flutter_test/flutter_test.dart';
import 'package:tu_turno/models/app_notification.dart';
import 'package:tu_turno/models/promotion.dart';
import 'package:tu_turno/models/queue_state.dart';
import 'package:tu_turno/models/restaurant.dart';
import 'package:tu_turno/models/turn.dart';

Turn _turn() => Turn(
      id: 't1',
      restaurantId: 'r12',
      restaurantName: 'Flamante Burgers',
      restaurantImage: 'https://example.com/a.jpg',
      restaurantAddress: 'Calle 47, Mérida',
      turnNumber: '#018',
      partySize: 4,
      position: 3,
      totalInQueue: 9,
      estimatedMinutes: 21,
      status: TurnStatus.upcoming,
      joinedAt: DateTime(2026, 11, 30, 10, 30),
      lastUpdated: DateTime(2026, 11, 30, 10, 45),
      waitDurationMinutes: 15,
      latitude: 20.9725,
      longitude: -89.6240,
    );

void main() {
  group('Turn ↔ Firestore', () {
    test('toMap/fromMap conserva todos los campos', () {
      final original = _turn();
      final restored = Turn.fromMap(original.id, original.toMap());

      expect(restored.id, original.id);
      expect(restored.restaurantId, 'r12');
      expect(restored.turnNumber, '#018');
      expect(restored.partySize, 4);
      expect(restored.position, 3);
      expect(restored.totalInQueue, 9);
      expect(restored.estimatedMinutes, 21);
      expect(restored.status, TurnStatus.upcoming);
      expect(restored.joinedAt, original.joinedAt);
      expect(restored.lastUpdated, original.lastUpdated);
      expect(restored.waitDurationMinutes, 15);
      expect(restored.latitude, closeTo(20.9725, 1e-9));
      expect(restored.longitude, closeTo(-89.6240, 1e-9));
    });

    test('tolera enteros enviados como texto (formato REST de Firestore)',
        () {
      final map = _turn().toMap()
        ..['position'] = '7'
        ..['partySize'] = '2'
        ..['latitude'] = '20.9';

      final restored = Turn.fromMap('t1', map);

      expect(restored.position, 7);
      expect(restored.partySize, 2);
      expect(restored.latitude, closeTo(20.9, 1e-9));
    });

    test('con campos ausentes usa valores seguros', () {
      final restored = Turn.fromMap('x', {'restaurantName': 'Solo nombre'});

      expect(restored.restaurantName, 'Solo nombre');
      expect(restored.status, TurnStatus.waiting);
      expect(restored.partySize, 1);
      expect(restored.joinedAt, isNotNull);
    });

    test('waitDurationMinutes nulo se conserva como nulo', () {
      final map = _turn().toMap()..['waitDurationMinutes'] = null;
      expect(Turn.fromMap('t1', map).waitDurationMinutes, isNull);
    });
  });

  group('AppNotification ↔ Firestore', () {
    test('round trip conserva tipo, lectura y fecha', () {
      final original = AppNotification(
        id: 'n1',
        title: '¡Tu turno está avanzando!',
        body: 'Posición 5',
        time: DateTime(2026, 12, 1, 9, 15),
        type: NotificationType.turn,
        isRead: false,
        icon: 'trending_up',
      );

      final restored =
          AppNotification.fromMap(original.id, original.toMap());

      expect(restored.title, original.title);
      expect(restored.type, NotificationType.turn);
      expect(restored.isRead, isFalse);
      expect(restored.time, original.time);
      expect(restored.icon, 'trending_up');
    });

    test('tipo desconocido cae a system', () {
      final restored = AppNotification.fromMap(
        'n',
        {'title': 'x', 'body': 'y', 'type': 'inventado'},
      );
      expect(restored.type, NotificationType.system);
      expect(restored.isRead, isFalse);
    });
  });

  group('Restaurant y Promotion ↔ Firestore', () {
    test('restaurant round trip', () {
      const r = Restaurant(
        id: 'r1',
        name: 'La Chaya Maya',
        category: 'Mexicana',
        subcategory: 'Yucateca',
        imageUrl: 'https://example.com/x.jpg',
        rating: 4.6,
        distance: '320 m',
        waitMinutes: 18,
        peopleWaiting: 5,
        queueStatus: QueueStatus.open,
        location: 'Centro, Mérida',
        schedule: 'Lun–Dom',
        description: 'Comida yucateca',
        latitude: 20.9698,
        longitude: -89.6228,
        tags: ['Yucateca', 'Centro'],
      );

      final restored = Restaurant.fromMap(r.id, r.toMap());

      expect(restored.id, 'r1');
      expect(restored.name, 'La Chaya Maya');
      expect(restored.rating, closeTo(4.6, 1e-9));
      expect(restored.waitMinutes, 18);
      expect(restored.queueStatus, QueueStatus.open);
      expect(restored.tags, ['Yucateca', 'Centro']);
      expect(restored.latitude, closeTo(20.9698, 1e-9));
    });

    test('promotion round trip', () {
      const p = Promotion(
        id: 'p1',
        restaurantId: 'r1',
        restaurantName: 'La Chaya Maya',
        title: '10% en bebidas',
        description: 'Al unirte a la fila',
        discount: '10%',
        validity: 'Vigente hasta 30 nov',
        distance: '320 m',
        imageUrl: 'https://example.com/p.jpg',
        category: 'Mexicana',
      );

      final restored = Promotion.fromMap(p.id, p.toMap());

      expect(restored.title, '10% en bebidas');
      expect(restored.discount, '10%');
      expect(restored.category, 'Mexicana');
    });
  });

  group('QueueState (fila compartida)', () {
    test('waitFor deriva el tiempo de espera de las personas', () {
      expect(QueueState.waitFor(0), 0);
      expect(QueueState.waitFor(1), QueueState.minWaitMinutes);
      expect(QueueState.waitFor(10), 10 * QueueState.minutesPerPerson);
    });

    test('statusFor marca busy por encima de 40 minutos', () {
      expect(QueueState.statusFor(10), QueueStatus.open);
      expect(QueueState.statusFor(41), QueueStatus.busy);
      expect(QueueState.statusFor(99, closed: true), QueueStatus.closed);
    });

    test('round trip', () {
      final q = QueueState(
        restaurantId: 'r12',
        peopleWaiting: 4,
        waitMinutes: 16,
        queueStatus: QueueStatus.open,
        updatedAt: DateTime(2026, 12, 1, 12),
      );

      final restored = QueueState.fromMap('r12', q.toMap());

      expect(restored.restaurantId, 'r12');
      expect(restored.peopleWaiting, 4);
      expect(restored.waitMinutes, 16);
      expect(restored.updatedAt, q.updatedAt);
    });
  });
}
