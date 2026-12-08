import '../../models/queue_state.dart';

/// Contrato de las **filas compartidas** (`queues/{restaurantId}`).
///
/// Punto 2/3 de la rúbrica: los tiempos de espera viven en la base de datos
/// y son los mismos para todos los usuarios; quien se une o cancela actualiza
/// el documento y el resto lo ve reflejado en tiempo real.
abstract class QueueRepository {
  /// Emite el mapa completo `restaurantId → estado` de las filas.
  Stream<Map<String, QueueState>> watchAll();

  /// Suma una persona a la fila del restaurante (al tomar turno).
  Future<void> addParty(String restaurantId, int partySize);

  /// Quita una persona de la fila (al cancelar o ser atendido).
  Future<void> removeParty(String restaurantId, int partySize);
}
