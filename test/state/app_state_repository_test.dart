import 'package:flutter_test/flutter_test.dart';
import 'package:tu_turno/data/mock_data.dart';
import 'package:tu_turno/data/repositories/in_memory_turn_repository.dart';
import 'package:tu_turno/models/restaurant.dart';
import 'package:tu_turno/models/turn.dart';
import 'package:tu_turno/state/app_state.dart';

Restaurant _restaurant() => const Restaurant(
      id: 'r12',
      name: 'Flamante Burgers',
      category: 'Hamburguesas',
      subcategory: 'Clásicas',
      imageUrl: 'https://example.com/a.jpg',
      rating: 4.7,
      distance: '350 m',
      waitMinutes: 12,
      peopleWaiting: 2,
      queueStatus: QueueStatus.open,
      location: 'Centro, Mérida',
      schedule: 'Diario',
      description: '',
      latitude: 20.9725,
      longitude: -89.6240,
    );

void main() {
  late InMemoryTurnRepository turns;
  late AppState state;

  setUp(() {
    turns = InMemoryTurnRepository();
    state = AppState(turnRepository: turns);
  });

  tearDown(() {
    state.dispose();
    turns.dispose();
  });

  group('AppState + repositorio de turnos (datos reales, no estáticos)', () {
    test('sin sesión conserva los datos de demostración', () {
      expect(state.history, MockData.history);
      expect(state.notifications, MockData.notifications);
      expect(state.activeTurn, isNull);
    });

    test('bindUser escucha el turno activo, historial y notificaciones',
        () async {
      state.bindUser('uid-1');
      await turns.saveActiveTurn('uid-1', Turn(
        id: 't_live',
        restaurantId: 'r12',
        restaurantName: 'Flamante Burgers',
        restaurantImage: '',
        restaurantAddress: 'Centro',
        turnNumber: '#099',
        partySize: 2,
        position: 1,
        totalInQueue: 3,
        estimatedMinutes: 8,
        status: TurnStatus.called,
        joinedAt: DateTime(2026, 12, 1, 11),
        lastUpdated: DateTime(2026, 12, 1, 11),
        latitude: 0,
        longitude: 0,
      ));
      await Future<void>.delayed(Duration.zero);

      expect(state.activeTurn?.id, 't_live');
      expect(state.activeTurn?.status, TurnStatus.called);
    });

    test('joinQueue guarda el turno activo y notifica en el repositorio',
        () async {
      state.bindUser('uid-1');

      await state.joinQueue(restaurant: _restaurant(), partySize: 3);
      await Future<void>.delayed(Duration.zero);

      final saved = await turns.watchActiveTurn('uid-1').first;
      expect(saved, isNotNull);
      expect(saved!.restaurantId, 'r12');
      expect(saved.partySize, 3);
      expect(state.activeTurn?.id, saved.id);
      expect(state.unreadCount, greaterThan(0));
    });

    test('cancelActiveTurn mueve el turno al historial del repositorio',
        () async {
      state.bindUser('uid-1');
      await state.joinQueue(restaurant: _restaurant(), partySize: 2);
      await Future<void>.delayed(Duration.zero);

      state.cancelActiveTurn();
      await Future<void>.delayed(Duration.zero);

      expect(state.activeTurn, isNull);
      final history = await turns.watchHistory('uid-1').first;
      expect(history.first.status, TurnStatus.cancelled);
      expect(history.first.restaurantId, 'r12');
    });

    test('unbindUser restaura los datos de demostración', () async {
      state.bindUser('uid-1');
      await state.joinQueue(restaurant: _restaurant(), partySize: 2);
      state.unbindUser();

      expect(state.activeTurn, isNull);
      expect(state.history, MockData.history);
      expect(state.notifications, MockData.notifications);
    });

    test('marcar notificaciones como leídas persiste en el repositorio',
        () async {
      state.bindUser('uid-1');
      await state.joinQueue(restaurant: _restaurant(), partySize: 2);
      await Future<void>.delayed(Duration.zero);

      state.markNotificationsRead();
      await Future<void>.delayed(Duration.zero);

      final list = await turns.watchNotifications('uid-1').first;
      expect(list.every((n) => n.isRead), isTrue);
      expect(state.unreadCount, 0);
    });
  });
}
