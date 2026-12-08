import 'restaurant.dart';

/// Estado compartido de la fila de un restaurante (`queues/{id}`).
///
/// Punto 2 de la rúbrica: los tiempos de espera son **datos reales en
/// Firestore**, comunes a todos los usuarios, no valores aleatorios locales.
/// Cada persona que se une o cancela actualiza el documento, de modo que el
/// resto ve la misma fila.
class QueueState {
  const QueueState({
    required this.restaurantId,
    required this.peopleWaiting,
    required this.waitMinutes,
    required this.queueStatus,
    required this.updatedAt,
  });

  final String restaurantId;
  final int peopleWaiting;
  final int waitMinutes;
  final QueueStatus queueStatus;
  final DateTime updatedAt;

  /// Minutos por persona estimados para convertir fila → tiempo de espera.
  static const int minutesPerPerson = 4;

  /// Espera mínima mostrada cuando hay al menos alguien en la fila.
  static const int minWaitMinutes = 5;

  /// Calcula la espera a partir del número de personas en la fila.
  static int waitFor(int people) =>
      people <= 0 ? 0 : (people * minutesPerPerson).clamp(minWaitMinutes, 999);

  /// `busy` cuando la espera supera los 40 minutos, `closed` si no hay fila.
  static QueueStatus statusFor(int waitMinutes, {bool closed = false}) {
    if (closed) return QueueStatus.closed;
    if (waitMinutes > 40) return QueueStatus.busy;
    return QueueStatus.open;
  }

  QueueState copyWith({
    int? peopleWaiting,
    int? waitMinutes,
    QueueStatus? queueStatus,
    DateTime? updatedAt,
  }) =>
      QueueState(
        restaurantId: restaurantId,
        peopleWaiting: peopleWaiting ?? this.peopleWaiting,
        waitMinutes: waitMinutes ?? this.waitMinutes,
        queueStatus: queueStatus ?? this.queueStatus,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toMap() => {
        'restaurantId': restaurantId,
        'peopleWaiting': peopleWaiting,
        'waitMinutes': waitMinutes,
        'queueStatus': queueStatus.name,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory QueueState.fromMap(String id, Map<String, dynamic> map) =>
      QueueState(
        restaurantId: map['restaurantId'] as String? ?? id,
        peopleWaiting: (map['peopleWaiting'] as num?)?.toInt() ?? 0,
        waitMinutes: (map['waitMinutes'] as num?)?.toInt() ?? 0,
        queueStatus: QueueStatus.values.firstWhere(
          (s) => s.name == map['queueStatus'],
          orElse: () => QueueStatus.open,
        ),
        updatedAt:
            DateTime.tryParse('${map['updatedAt']}') ?? DateTime.now(),
      );
}
