import 'dart:async';

import 'favorites_repository.dart';

/// Implementación en memoria de [FavoritesRepository] (pruebas y modo demo).
class InMemoryFavoritesRepository implements FavoritesRepository {
  InMemoryFavoritesRepository({Set<String>? initial}) {
    if (initial != null && initial.isNotEmpty) {
      _byUser['demo'] = Set<String>.from(initial);
    }
  }

  final Map<String, Set<String>> _byUser = {};
  final _controller = StreamController<Set<String>>.broadcast();

  Set<String> _of(String uid) => _byUser.putIfAbsent(uid, () => <String>{});

  @override
  Stream<Set<String>> watch(String uid) async* {
    yield Set<String>.unmodifiable(_of(uid));
    yield* _controller.stream;
  }

  @override
  Future<bool> toggle(String uid, String restaurantId) async {
    final set = _of(uid);
    final added = !set.remove(restaurantId);
    if (added) set.add(restaurantId);
    _controller.add(Set<String>.unmodifiable(set));
    return added;
  }

  /// Solo para aserciones en pruebas.
  Set<String> of(String uid) => Set<String>.unmodifiable(_of(uid));

  void dispose() => _controller.close();
}
