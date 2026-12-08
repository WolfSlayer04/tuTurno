enum QueueStatus { open, busy, closed }

class Restaurant {
  final String id;
  final String name;
  final String category;
  final String subcategory;
  final String imageUrl;
  final double rating;
  final String distance;
  final int waitMinutes;
  final int peopleWaiting;
  final QueueStatus queueStatus;
  final String location;
  final String schedule;
  final String description;
  final List<String> tags;
  final double latitude;
  final double longitude;

  const Restaurant({
    required this.id,
    required this.name,
    required this.category,
    required this.subcategory,
    required this.imageUrl,
    required this.rating,
    required this.distance,
    required this.waitMinutes,
    required this.peopleWaiting,
    required this.queueStatus,
    required this.location,
    required this.schedule,
    required this.description,
    required this.latitude,
    required this.longitude,
    this.tags = const [],
  });

  Restaurant copyWith({
    int? waitMinutes,
    int? peopleWaiting,
    QueueStatus? queueStatus,
  }) {
    return Restaurant(
      id: id,
      name: name,
      category: category,
      subcategory: subcategory,
      imageUrl: imageUrl,
      rating: rating,
      distance: distance,
      waitMinutes: waitMinutes ?? this.waitMinutes,
      peopleWaiting: peopleWaiting ?? this.peopleWaiting,
      queueStatus: queueStatus ?? this.queueStatus,
      location: location,
      schedule: schedule,
      description: description,
      latitude: latitude,
      longitude: longitude,
      tags: tags,
    );
  }

  String get queueLabel {
    switch (queueStatus) {
      case QueueStatus.open:
        return 'Fila abierta';
      case QueueStatus.busy:
        return 'Alta demanda';
      case QueueStatus.closed:
        return 'Fila cerrada';
    }
  }

  // ---------------------------------------------------------- Firestore --

  /// Serializa el catálogo para `restaurants/{id}` (sembrado con la CLI y
  /// editables desde la consola de Firebase).
  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'subcategory': subcategory,
        'imageUrl': imageUrl,
        'rating': rating,
        'distance': distance,
        'waitMinutes': waitMinutes,
        'peopleWaiting': peopleWaiting,
        'queueStatus': queueStatus.name,
        'location': location,
        'schedule': schedule,
        'description': description,
        'tags': tags,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory Restaurant.fromMap(String id, Map<String, dynamic> map) =>
      Restaurant(
        id: id,
        name: map['name'] as String? ?? '',
        category: map['category'] as String? ?? '',
        subcategory: map['subcategory'] as String? ?? '',
        imageUrl: map['imageUrl'] as String? ?? '',
        rating: (map['rating'] as num?)?.toDouble() ?? 0,
        distance: map['distance'] as String? ?? '',
        waitMinutes: (map['waitMinutes'] as num?)?.toInt() ?? 0,
        peopleWaiting: (map['peopleWaiting'] as num?)?.toInt() ?? 0,
        queueStatus: QueueStatus.values.firstWhere(
          (s) => s.name == map['queueStatus'],
          orElse: () => QueueStatus.open,
        ),
        location: map['location'] as String? ?? '',
        schedule: map['schedule'] as String? ?? '',
        description: map['description'] as String? ?? '',
        tags: (map['tags'] as List?)?.map((e) => '$e').toList() ?? const [],
        latitude: (map['latitude'] as num?)?.toDouble() ?? 0,
        longitude: (map['longitude'] as num?)?.toDouble() ?? 0,
      );
}
