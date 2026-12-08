import 'package:cloud_firestore/cloud_firestore.dart';

import 'favorites_repository.dart';

/// Implementación real de [FavoritesRepository] sobre **Cloud Firestore**.
///
/// Documento `users/{uid}/favorites/{restaurantId}` con
/// `{ restaurantId, addedAt }`: borrar el documento quita el favorito, de
/// modo que la lectura (`snapshots()`) siempre refleja el conjunto actual
/// en todos los dispositivos con la misma cuenta.
class FirestoreFavoritesRepository implements FavoritesRepository {
  FirestoreFavoritesRepository({FirebaseFirestore? database})
      : _db = database ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('favorites');

  @override
  Stream<Set<String>> watch(String uid) => _col(uid).snapshots().map(
        (snap) => snap.docs.map((d) => d.id).toSet(),
      );

  @override
  Future<bool> toggle(String uid, String restaurantId) async {
    final doc = _col(uid).doc(restaurantId);
    final exists = (await doc.get()).exists;
    if (exists) {
      await doc.delete();
      return false;
    }
    await doc.set({
      'restaurantId': restaurantId,
      'addedAt': FieldValue.serverTimestamp(),
    });
    return true;
  }
}
