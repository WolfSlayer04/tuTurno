import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/queue_state.dart';
import '../../models/restaurant.dart';
import 'queue_repository.dart';

/// Implementación real de [QueueRepository] sobre **Cloud Firestore**.
///
/// Documento `queues/{restaurantId}`:
/// `{ restaurantId, peopleWaiting, waitMinutes, queueStatus, updatedAt }`.
///
/// Las escrituras usan transacciones para que dos usuarios que se unan a la
/// vez no se pisen el incremento. `waitMinutes` se deriva del número de
/// personas (`QueueState.waitFor`), de modo que el tiempo de espera mostrado
/// es un dato calculado sobre datos reales, no un valor aleatorio.
class FirestoreQueueRepository implements QueueRepository {
  FirestoreQueueRepository({FirebaseFirestore? database})
      : _db = database ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _queues =>
      _db.collection('queues');

  @override
  Stream<Map<String, QueueState>> watchAll() => _queues.snapshots().map(
        (snap) => {
          for (final doc in snap.docs) doc.id: QueueState.fromMap(doc.id, doc.data()),
        },
      );

  @override
  Future<void> addParty(String restaurantId, int partySize) =>
      _update(restaurantId, delta: partySize < 1 ? 1 : partySize);

  @override
  Future<void> removeParty(String restaurantId, int partySize) =>
      _update(restaurantId, delta: partySize < 1 ? -1 : -partySize);

  Future<void> _update(String restaurantId, {required int delta}) {
    return _db.runTransaction((transaction) async {
      final ref = _queues.doc(restaurantId);
      final snapshot = await transaction.get(ref);

      final current = snapshot.exists
          ? QueueState.fromMap(restaurantId, snapshot.data()!)
          : QueueState(
              restaurantId: restaurantId,
              peopleWaiting: 0,
              waitMinutes: 0,
              queueStatus: QueueStatus.open,
              updatedAt: DateTime.now(),
            );

      final people = (current.peopleWaiting + delta).clamp(0, 1000);
      final wait = QueueState.waitFor(people);
      final updated = QueueState(
        restaurantId: restaurantId,
        peopleWaiting: people,
        waitMinutes: wait,
        queueStatus: QueueState.statusFor(wait),
        updatedAt: DateTime.now(),
      );

      transaction.set(ref, updated.toMap());
    });
  }
}
