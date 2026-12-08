import 'package:flutter_test/flutter_test.dart';
import 'package:tu_turno/data/repositories/in_memory_favorites_repository.dart';
import 'package:tu_turno/state/app_state.dart';

void main() {
  late InMemoryFavoritesRepository favorites;
  late AppState state;

  setUp(() {
    favorites = InMemoryFavoritesRepository();
    state = AppState(favoritesRepository: favorites);
  });

  tearDown(() {
    state.dispose();
    favorites.dispose();
  });

  group('Restaurantes favoritos (datos reales)', () {
    test('sin sesión el favorito queda solo en local', () async {
      await state.toggleFavorite('r12');

      expect(state.isFavorite('r12'), isTrue);
      // Sin uid no hay dónde guardarlo en la base de datos.
      expect(favorites.of('nobody'), isEmpty);
    });

    test('con sesión se guarda en el repositorio y el stream lo refleja',
        () async {
      state.bindUser('uid-1');

      await state.toggleFavorite('r12');
      await pumpEventQueue();

      expect(favorites.of('uid-1'), contains('r12'));
      expect(state.favoriteIds, contains('r12'));
    });

    test('volver a tocar quita el favorito', () async {
      state.bindUser('uid-1');

      await state.toggleFavorite('r12');
      await pumpEventQueue();
      await state.toggleFavorite('r12');
      await pumpEventQueue();

      expect(state.isFavorite('r12'), isFalse);
      expect(favorites.of('uid-1'), isNot(contains('r12')));
    });

    test('al cerrar sesión se limpian los favoritos', () async {
      state.bindUser('uid-1');
      await state.toggleFavorite('r12');
      await pumpEventQueue();

      state.unbindUser();

      expect(state.favoriteIds, isEmpty);
      expect(state.isFavorite('r12'), isFalse);
    });
  });

  group('Filtros de la lista', () {
    test('categoría recorta la lista', () {
      final all = state.nearbyRestaurants.length;
      state.setCategory('Sushi');
      final filtered = state.nearbyRestaurants;

      expect(state.selectedCategory, 'Sushi');
      expect(filtered.length, lessThan(all));
      expect(filtered.every((r) => r.category == 'Sushi'), isTrue);
    });

    test('tocar la misma categoría quita el filtro', () {
      state.setCategory('Sushi');
      state.setCategory('Sushi');
      expect(state.selectedCategory, isNull);
    });

    test('zona recorta por ubicación', () {
      state.setZone('Centro');
      expect(state.selectedZone, 'Centro');

      final list = state.nearbyRestaurants;
      expect(list, isNotEmpty);
      // "Centro" incluye los barrios céntricos (Santa Lucía, Santa Ana,
      // Calle 47, Plaza Grande) además del literal.
      const centroKeywords = [
        'centro',
        'santa luc',
        'santa ana',
        'plaza grande',
        'calle 47',
      ];
      expect(
        list.every(
          (r) => centroKeywords.any((k) => r.location.toLowerCase().contains(k)),
        ),
        isTrue,
        reason: 'solo deben quedar restaurantes del centro',
      );

      state.setZone('Centro'); // tocar de nuevo la limpia
      expect(state.selectedZone, isNull);
      state.setZone('Todas');
      expect(state.selectedZone, isNull);
    });

    test('ordenar por espera usa el tiempo de fila', () {
      state.setSort(RestaurantSort.wait);
      final list = state.nearbyRestaurants;

      for (var i = 1; i < list.length; i++) {
        expect(
          list[i - 1].waitMinutes <= list[i].waitMinutes,
          isTrue,
          reason: 'la lista debe ir de menor a mayor espera',
        );
      }
    });

    test('ordenar por valoración usa el rating', () {
      state.setSort(RestaurantSort.rating);
      final list = state.nearbyRestaurants;

      for (var i = 1; i < list.length; i++) {
        expect(list[i - 1].rating >= list[i].rating, isTrue);
      }
    });

    test('clearFilters restablece todo', () {
      state.setCategory('Sushi');
      state.setZone('Centro');
      state.setSort(RestaurantSort.wait);
      state.setSearch('taco');
      expect(state.hasFilters, isTrue);

      state.clearFilters();

      expect(state.hasFilters, isFalse);
      expect(state.selectedCategory, isNull);
      expect(state.selectedZone, isNull);
      expect(state.searchQuery, isEmpty);
      expect(state.sort, RestaurantSort.distance);
    });

    test('las categorías provienen del catálogo real', () {
      expect(state.categories, isNotEmpty);
      expect(state.categories, contains('Mexicana'));
      expect(state.categories, equals([...state.categories]..sort()));
    });
  });
}
