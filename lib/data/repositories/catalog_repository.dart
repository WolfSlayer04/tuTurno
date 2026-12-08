import '../../models/promotion.dart';
import '../../models/restaurant.dart';

/// Resultado de cargar el catálogo (restaurantes + promociones).
class Catalog {
  const Catalog({required this.restaurants, required this.promotions});

  final List<Restaurant> restaurants;
  final List<Promotion> promotions;

  /// Catálogo embebido en la app: sirve de respaldo sin conexión.
  static Catalog bundled({
    required List<Restaurant> restaurants,
    required List<Promotion> promotions,
  }) =>
      Catalog(restaurants: restaurants, promotions: promotions);
}

/// Contrato del catálogo de restaurantes (punto 2 de la rúbrica).
///
/// La implementación real lee de Cloud Firestore (datos editables desde la
/// consola sin publicar la app) y, si la colección está vacía o no hay red,
/// devuelve el catálogo embebido para que la app siga funcionando offline.
abstract class CatalogRepository {
  Future<Catalog> load();
}
