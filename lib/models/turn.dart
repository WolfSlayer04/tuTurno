enum TurnStatus {
  waiting,
  upcoming,
  called,
  attended,
  cancelled,
  noShow,
}

extension TurnStatusX on TurnStatus {
  String get label {
    switch (this) {
      case TurnStatus.waiting:
        return 'Esperando';
      case TurnStatus.upcoming:
        return 'Próximo';
      case TurnStatus.called:
        return 'Llamado';
      case TurnStatus.attended:
        return 'Atendido';
      case TurnStatus.cancelled:
        return 'Cancelado';
      case TurnStatus.noShow:
        return 'No presentado';
    }
  }

  bool get isActive =>
      this == TurnStatus.waiting ||
      this == TurnStatus.upcoming ||
      this == TurnStatus.called;
}

class Turn {
  final String id;
  final String restaurantId;
  final String restaurantName;
  final String restaurantImage;
  final String restaurantAddress;
  final String turnNumber;
  final int partySize;
  final int position;
  final int totalInQueue;
  final int estimatedMinutes;
  final TurnStatus status;
  final DateTime joinedAt;
  final DateTime lastUpdated;
  final int? waitDurationMinutes;
  final double latitude;
  final double longitude;

  const Turn({
    required this.id,
    required this.restaurantId,
    required this.restaurantName,
    required this.restaurantImage,
    required this.restaurantAddress,
    required this.turnNumber,
    required this.partySize,
    required this.position,
    required this.totalInQueue,
    required this.estimatedMinutes,
    required this.status,
    required this.joinedAt,
    required this.lastUpdated,
    required this.latitude,
    required this.longitude,
    this.waitDurationMinutes,
  });

  double get progress {
    if (totalInQueue <= 0) return 1;
    final advanced = (totalInQueue - position + 1).clamp(0, totalInQueue);
    return advanced / totalInQueue;
  }

  Turn copyWith({
    int? position,
    int? totalInQueue,
    int? estimatedMinutes,
    TurnStatus? status,
    DateTime? lastUpdated,
    int? waitDurationMinutes,
  }) {
    return Turn(
      id: id,
      restaurantId: restaurantId,
      restaurantName: restaurantName,
      restaurantImage: restaurantImage,
      restaurantAddress: restaurantAddress,
      turnNumber: turnNumber,
      partySize: partySize,
      position: position ?? this.position,
      totalInQueue: totalInQueue ?? this.totalInQueue,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      status: status ?? this.status,
      joinedAt: joinedAt,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      waitDurationMinutes: waitDurationMinutes ?? this.waitDurationMinutes,
      latitude: latitude,
      longitude: longitude,
    );
  }

  // ---------------------------------------------------------- Firestore --

  /// Serializa a un mapa plano para `users/{uid}/turns|history/{id}`.
  ///
  /// Las fechas van como ISO-8601 (texto) para que el modelo siga siendo
  /// puro y no dependa de `Timestamp` de Firebase.
  Map<String, dynamic> toMap() => {
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'restaurantImage': restaurantImage,
        'restaurantAddress': restaurantAddress,
        'turnNumber': turnNumber,
        'partySize': partySize,
        'position': position,
        'totalInQueue': totalInQueue,
        'estimatedMinutes': estimatedMinutes,
        'status': status.name,
        'joinedAt': joinedAt.toIso8601String(),
        'lastUpdated': lastUpdated.toIso8601String(),
        'waitDurationMinutes': waitDurationMinutes,
        'latitude': latitude,
        'longitude': longitude,
      };

  /// Reconstruye desde un documento de Firestore.
  factory Turn.fromMap(String id, Map<String, dynamic> map) => Turn(
        id: id,
        restaurantId: map['restaurantId'] as String? ?? '',
        restaurantName: map['restaurantName'] as String? ?? '',
        restaurantImage: map['restaurantImage'] as String? ?? '',
        restaurantAddress: map['restaurantAddress'] as String? ?? '',
        turnNumber: map['turnNumber'] as String? ?? '',
        partySize: _asInt(map['partySize'], 1),
        position: _asInt(map['position']),
        totalInQueue: _asInt(map['totalInQueue']),
        estimatedMinutes: _asInt(map['estimatedMinutes']),
        status: TurnStatus.values.firstWhere(
          (s) => s.name == map['status'],
          orElse: () => TurnStatus.waiting,
        ),
        joinedAt: DateTime.tryParse('${map['joinedAt']}') ?? DateTime.now(),
        lastUpdated: DateTime.tryParse('${map['lastUpdated']}') ??
            DateTime.tryParse('${map['joinedAt']}') ??
            DateTime.now(),
        waitDurationMinutes: map['waitDurationMinutes'] == null
            ? null
            : _asInt(map['waitDurationMinutes']),
        latitude: _asDouble(map['latitude']),
        longitude: _asDouble(map['longitude']),
      );
}

/// Firestore REST devuelve los enteros como texto (`{"integerValue":"3"}`)
/// y la SDK de Flutter como `int`; ambos formatos se toleran aquí.
int _asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _asDouble(Object? value, [double fallback = 0]) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}
