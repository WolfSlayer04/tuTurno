class Promotion {
  final String id;
  final String restaurantId;
  final String restaurantName;
  final String title;
  final String description;
  final String discount;
  final String validity;
  final String distance;
  final String imageUrl;
  final String category;

  const Promotion({
    required this.id,
    required this.restaurantId,
    required this.restaurantName,
    required this.title,
    required this.description,
    required this.discount,
    required this.validity,
    required this.distance,
    required this.imageUrl,
    required this.category,
  });

  Map<String, dynamic> toMap() => {
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'title': title,
        'description': description,
        'discount': discount,
        'validity': validity,
        'distance': distance,
        'imageUrl': imageUrl,
        'category': category,
      };

  factory Promotion.fromMap(String id, Map<String, dynamic> map) => Promotion(
        id: id,
        restaurantId: map['restaurantId'] as String? ?? '',
        restaurantName: map['restaurantName'] as String? ?? '',
        title: map['title'] as String? ?? '',
        description: map['description'] as String? ?? '',
        discount: map['discount'] as String? ?? '',
        validity: map['validity'] as String? ?? '',
        distance: map['distance'] as String? ?? '',
        imageUrl: map['imageUrl'] as String? ?? '',
        category: map['category'] as String? ?? '',
      );
}
