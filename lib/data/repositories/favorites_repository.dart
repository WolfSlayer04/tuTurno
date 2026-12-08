/// Contrato de **restaurantes favoritos** del usuario.
///
/// Punto 2 de la rúbrica: los favoritos viven en la base de datos
/// (`users/{uid}/favorites/{restaurantId}`) y se comparten entre
/// dispositivos; la implementación en memoria se usa en las pruebas.
abstract class FavoritesRepository {
  /// Emite el conjunto de identificadores favoritos del usuario.
  Stream<Set<String>> watch(String uid);

  /// Agrega el restaurante a favoritos si no estaba; lo quita en caso
  /// contrario (alterna). Devuelve `true` si quedó como favorito.
  Future<bool> toggle(String uid, String restaurantId);
}
