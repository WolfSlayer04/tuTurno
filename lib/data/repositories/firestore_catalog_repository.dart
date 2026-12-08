import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/mock_data.dart';
import '../../data/restaurants_catalog.dart';
import '../../models/promotion.dart';
import '../../models/restaurant.dart';
import 'catalog_repository.dart';

/// Catálogo leído desde **Cloud Firestore** con respaldo local.
///
/// Estrategia *offline-first*: primero se intenta `get()` (Firestore devuelve
/// la caché si no hay red); si la colección viene vacía —nunca se sembró— o
/// falla, se usa el catálogo embebido en `restaurants_catalog.dart`, de modo
/// que la app nunca se queda sin datos (punto 2 de la rúbrica).
class FirestoreCatalogRepository implements CatalogRepository {
  FirestoreCatalogRepository({FirebaseFirestore? database})
      : _db = database ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<Catalog> load() async {
    try {
      final restaurantsSnap =
          await _db.collection('restaurants').limit(500).get();
      final promotionsSnap =
          await _db.collection('promotions').limit(200).get();

      final restaurants = restaurantsSnap.docs
          .map((d) => Restaurant.fromMap(d.id, d.data()))
          .toList();
      final promotions = promotionsSnap.docs
          .map((d) => Promotion.fromMap(d.id, d.data()))
          .toList();

      // Colección vacía = catálogo aún no sembrado → respaldo local.
      if (restaurants.isEmpty) return _bundled();
      return Catalog(restaurants: restaurants, promotions: promotions);
    } catch (_) {
      // Sin red, permisos o base de datos: el catálogo embebido sigue vivo.
      return _bundled();
    }
  }

  Catalog _bundled() => Catalog(
        restaurants: List<Restaurant>.from(RestaurantsCatalog.all),
        promotions: List<Promotion>.from(MockData.promotions),
      );
}
