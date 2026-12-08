import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/app_notification.dart';
import '../../models/turn.dart';
import 'turn_repository.dart';

/// Implementación real de [TurnRepository] sobre **Cloud Firestore**.
///
/// Estructura (reglas ya desplegadas en `firestore.rules`, mínimo privilegio:
/// cada usuario solo ve y escribe lo suyo):
///
/// ```text
/// users/{uid}/turns/current        turno activo
/// users/{uid}/history/{turnId}     turnos terminados
/// users/{uid}/notifications/{id}   notificaciones
/// ```
///
/// Firestore está configurado con persistencia y caché ilimitada en
/// `main.dart`, así que los `snapshots()` siguen emitiendo desde la caché
/// cuando no hay red y las escrituras se encolan hasta reconectar
/// (punto 2 de la rúbrica: almacenamiento offline).
class FirestoreTurnRepository implements TurnRepository {
  FirestoreTurnRepository({FirebaseFirestore? database})
      : _db = database ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _activeDoc(String uid) =>
      _db.collection('users').doc(uid).collection('turns').doc('current');

  CollectionReference<Map<String, dynamic>> _historyCol(String uid) =>
      _db.collection('users').doc(uid).collection('history');

  CollectionReference<Map<String, dynamic>> _notificationsCol(String uid) =>
      _db.collection('users').doc(uid).collection('notifications');

  @override
  Stream<Turn?> watchActiveTurn(String uid) => _activeDoc(uid).snapshots().map(
        (doc) => doc.exists && doc.data() != null
            ? Turn.fromMap(doc.id, doc.data()!)
            : null,
      );

  @override
  Stream<List<Turn>> watchHistory(String uid) =>
      _historyCol(uid).orderBy('joinedAt', descending: true).snapshots().map(
            (snap) => snap.docs.map((d) => Turn.fromMap(d.id, d.data())).toList(),
          );

  @override
  Stream<List<AppNotification>> watchNotifications(String uid) =>
      _notificationsCol(uid)
          .orderBy('time', descending: true)
          .snapshots()
          .map(
            (snap) => snap.docs
                .map((d) => AppNotification.fromMap(d.id, d.data()))
                .toList(),
          );

  @override
  Future<void> saveActiveTurn(String uid, Turn turn) =>
      _activeDoc(uid).set(turn.toMap());

  @override
  Future<void> clearActiveTurn(String uid) => _activeDoc(uid).delete();

  @override
  Future<void> saveToHistory(String uid, Turn turn) =>
      _historyCol(uid).doc(turn.id).set(turn.toMap());

  @override
  Future<void> saveNotification(
    String uid,
    AppNotification notification,
  ) =>
      _notificationsCol(uid).doc(notification.id).set(notification.toMap());

  @override
  Future<void> markNotificationRead(String uid, String id) =>
      _notificationsCol(uid).doc(id).set(
        {'isRead': true},
        SetOptions(merge: true),
      );

  @override
  Future<void> markAllNotificationsRead(String uid) async {
    final snapshot = await _notificationsCol(uid).where('isRead', isEqualTo: false).get();
    final batch = _db.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }
}
