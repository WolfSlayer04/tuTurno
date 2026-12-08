import '../../models/app_notification.dart';
import '../../models/turn.dart';

/// Contrato de datos de turnos (capa de dominio del patrón MVVM).
///
/// La UI y los ViewModels dependen **solo** de esta abstracción: el
/// repositorio real usa Cloud Firestore (con caché offline), y los tests
/// usan [InMemoryTurnRepository] sin tocar Firebase.
abstract class TurnRepository {
  /// Turno activo del usuario (`users/{uid}/turns/current`). `null` si no
  /// tiene uno en curso.
  Stream<Turn?> watchActiveTurn(String uid);

  /// Historial del usuario, del más reciente al más antiguo.
  Stream<List<Turn>> watchHistory(String uid);

  /// Notificaciones del usuario, de la más reciente a la más antigua.
  Stream<List<AppNotification>> watchNotifications(String uid);

  /// Crea o actualiza el turno activo.
  Future<void> saveActiveTurn(String uid, Turn turn);

  /// Elimina el turno activo (al cancelarlo o al atenderlo).
  Future<void> clearActiveTurn(String uid);

  /// Mueve un turno terminado al historial.
  Future<void> saveToHistory(String uid, Turn turn);

  /// Agrega una notificación.
  Future<void> saveNotification(String uid, AppNotification notification);

  /// Marca una notificación como leída.
  Future<void> markNotificationRead(String uid, String id);

  /// Marca todas como leídas.
  Future<void> markAllNotificationsRead(String uid);
}
