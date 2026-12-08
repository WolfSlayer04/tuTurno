import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/mock_data.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/repositories/favorites_repository.dart';
import '../data/repositories/in_memory_favorites_repository.dart';
import '../data/repositories/in_memory_turn_repository.dart';
import '../data/repositories/queue_repository.dart';
import '../data/repositories/turn_repository.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/promotion.dart';
import '../models/queue_state.dart';
import '../models/restaurant.dart';
import '../models/turn.dart';
import '../services/location_service.dart';

/// Criterio de orden de la lista de restaurantes.
enum RestaurantSort {
  /// Del más cercano al más lejano (GPS del usuario).
  distance,

  /// Menor tiempo de espera primero.
  wait,

  /// Mejor calificación primero.
  rating,
}

class AppState extends ChangeNotifier {
  AppState({
    LocationService? locationService,
    TurnRepository? turnRepository,
    QueueRepository? queueRepository,
    CatalogRepository? catalogRepository,
    FavoritesRepository? favoritesRepository,
  })  : _locationService = locationService,
        _turnRepository = turnRepository ?? InMemoryTurnRepository(),
        _queueRepository = queueRepository,
        _catalogRepository = catalogRepository,
        _favoritesRepository = favoritesRepository ?? InMemoryFavoritesRepository(),
        _usesSharedQueues = queueRepository != null {
    // Con repositorio compartido los tiempos vienen de Firestore; sin él
    // (tests / modo invitado) se mantiene la simulación local.
    if (_usesSharedQueues) {
      _queuesSub = _queueRepository!.watchAll().listen((queues) {
        if (_disposed) return;
        _sharedQueues = queues;
        _applySharedQueues();
        notifyListeners();
      });
    } else {
      _startRestaurantFluctuations();
    }

    // Catálogo real desde Firestore con respaldo al embebido.
    if (_catalogRepository != null) _loadCatalog();
  }

  final _random = Random();

  /// Servicio de ubicación real (punto 7: permisos). `null` en los tests,
  /// donde no hay plataforma ni permisos que pedir.
  final LocationService? _locationService;

  /// Datos de turnos/historial/notificaciones (Firestore o memoria local).
  final TurnRepository _turnRepository;

  /// Filas compartidas entre usuarios. `null` = no hay datos compartidos.
  final QueueRepository? _queueRepository;

  /// Catálogo de restaurantes/promociones. `null` = se usa el embebido.
  final CatalogRepository? _catalogRepository;

  /// Restaurantes favoritos del usuario (Firestore o memoria local).
  final FavoritesRepository _favoritesRepository;

  /// `true` cuando las filas vienen de la base de datos compartida.
  final bool _usesSharedQueues;

  /// UID del usuario con sesión; `null` en modo invitado/pruebas.
  String? _uid;

  /// Último snapshot de `queues/{id}` leído de Firestore.
  Map<String, QueueState> _sharedQueues = const {};

  /// Identificadores de restaurantes favoritos del usuario con sesión.
  Set<String> favoriteIds = <String>{};

  StreamSubscription<Map<String, QueueState>>? _queuesSub;
  StreamSubscription<Turn?>? _activeTurnSub;
  StreamSubscription<List<Turn>>? _historySub;
  StreamSubscription<List<AppNotification>>? _notificationsSub;
  StreamSubscription<Set<String>>? _favoritesSub;

  String userName = MockData.userName;
  String userFullName = MockData.userFullName;
  String userEmail = MockData.userEmail;
  String location = MockData.location;

  /// Ubicación del usuario: arranca en el punto demo de Mérida y se
  /// sustituye por la real (GPS) cuando se concede el permiso.
  double userLatitude = MockData.userLatitude;
  double userLongitude = MockData.userLongitude;
  bool isLocationPrecise = false;

  /// Último resultado del pedido de permiso, para mostrarlo en la UI.
  LocationAccess? locationAccess;

  List<Restaurant> restaurants = List.from(MockData.restaurants);
  List<Promotion> promotions = List.from(MockData.promotions);
  List<AppNotification> notifications = List.from(MockData.notifications);
  List<Turn> history = List.from(MockData.history);

  Turn? activeTurn;
  String? selectedCategory;
  String? selectedZone;

  /// Criterio de orden de la lista principal (punto 4: filtros funcionales).
  RestaurantSort sort = RestaurantSort.distance;
  String searchQuery = '';
  int bottomIndex = 0;

  static const zones = [
    'Todas',
    'Centro',
    'Montejo',
    'Altabrisa',
    'García Ginerés',
    'Norte',
    'Sur',
  ];

  Timer? _queueTimer;
  Timer? _restaurantTimer;
  bool _disposed = false;

  /// Solicita el permiso de ubicación y actualiza las coordenadas usadas
  /// para ordenar por distancia y para el origen del mapa.
  ///
  /// Es idempotente: solo pide una vez y degrada al punto demo si el usuario
  /// deniega. Sin [LocationService] (tests) no hace nada.
  Future<void> initLocation() async {
    final service = _locationService;
    if (service == null || _disposed) return;

    final position = await service.locate();
    if (_disposed) return;

    locationAccess = await service
        .requestPermission()
        .catchError((_) => LocationAccess.unavailable);
    if (_disposed) return;

    if (position != null) {
      userLatitude = position.latitude;
      userLongitude = position.longitude;
      isLocationPrecise = position.isPrecise;
      if (position.isPrecise) location = 'Ubicación actual';
    }
    notifyListeners();
  }

  /// Reintenta obtener la ubicación (botón "reintentar" de la UI).
  Future<void> retryLocation() => initLocation();

  /// Abre los ajustes de la app cuando el permiso quedó bloqueado.
  Future<bool?> openLocationSettings() async =>
      _locationService?.openSettings();

  /// Aplica la sesión de Firebase al estado global de la UI (saludo,
  /// perfil e historial visibles). `null` vuelve al perfil de invitado.
  ///
  /// Usa `notify: false` al sincronizar durante el arranque para no notificar
  /// a los widgets dentro de la fase de construcción del primer frame.
  void applyAuthUser(AppUser? user, {bool notify = true}) {
    if (user == null) {
      userName = MockData.userName;
      userFullName = MockData.userFullName;
      userEmail = MockData.userEmail;
      if (!isLocationPrecise) location = MockData.location;
    } else {
      userFullName = user.displayName;
      userName = user.firstName;
      userEmail = user.email;
      // La ubicación GPS tiene prioridad sobre la del perfil.
      if (!isLocationPrecise) location = user.location ?? MockData.location;
    }
    if (notify) notifyListeners();
  }

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  // ------------------------------------------------------- sesión y datos --

  /// Vincula los repositorios al usuario con sesión y empieza a escuchar
  /// su turno activo, historial y notificaciones en tiempo real.
  ///
  /// Sin sesión (`null`) se desvincula y la UI conserva los datos de
  /// demostración. Se llama desde `_SessionBinder` cuando cambia la sesión.
  void bindUser(String? uid, {bool notify = true}) {
    if (uid == null) {
      unbindUser(notify: notify);
      return;
    }
    if (uid == _uid) return;
    unbindUser(notify: false);
    _uid = uid;

    _activeTurnSub = _turnRepository.watchActiveTurn(uid).listen((turn) {
      if (_disposed) return;
      activeTurn = turn;
      notifyListeners();
    });

    _historySub = _turnRepository.watchHistory(uid).listen((items) {
      if (_disposed) return;
      history = items;
      notifyListeners();
    });

    _notificationsSub =
        _turnRepository.watchNotifications(uid).listen((items) {
      if (_disposed) return;
      notifications = items;
      notifyListeners();
    });

    _favoritesSub = _favoritesRepository.watch(uid).listen((ids) {
      if (_disposed) return;
      favoriteIds = ids;
      notifyListeners();
    });

    if (notify) notifyListeners();
  }

  /// Deja de escuchar los datos del usuario (al cerrar sesión).
  void unbindUser({bool notify = true}) {
    _activeTurnSub?.cancel();
    _historySub?.cancel();
    _notificationsSub?.cancel();
    _favoritesSub?.cancel();
    _activeTurnSub = null;
    _historySub = null;
    _notificationsSub = null;
    _favoritesSub = null;
    _uid = null;
    activeTurn = null;
    history = List.from(MockData.history);
    notifications = List.from(MockData.notifications);
    favoriteIds = <String>{};
    if (notify) notifyListeners();
  }

  /// ¿Es este restaurante favorito del usuario?
  bool isFavorite(String restaurantId) => favoriteIds.contains(restaurantId);

  /// Agrega/quita de favoritos en Firestore (y en la UI al instante).
  Future<void> toggleFavorite(String restaurantId) async {
    if (restaurantId.isEmpty) return;
    // Sin sesión solo se refleja en local: no hay dónde guardarlo.
    if (!_canPersist) {
      final updated = Set<String>.from(favoriteIds);
      if (!updated.remove(restaurantId)) updated.add(restaurantId);
      favoriteIds = updated;
      notifyListeners();
      return;
    }
    // Actualización optimista para que el corazón responda de inmediato.
    final previous = Set<String>.from(favoriteIds);
    final updated = Set<String>.from(favoriteIds);
    final willBeFavorite = !updated.remove(restaurantId);
    if (willBeFavorite) updated.add(restaurantId);
    favoriteIds = updated;
    notifyListeners();

    try {
      await _favoritesRepository.toggle(_uid!, restaurantId);
    } catch (_) {
      // Sin red o sin permisos: se revierte al último estado confirmado.
      favoriteIds = previous;
      notifyListeners();
    }
  }

  bool get _canPersist => _uid != null;

  /// Carga el catálogo desde Firestore (con respaldo al embebido).
  Future<void> _loadCatalog() async {
    final catalog = await _catalogRepository!.load();
    if (_disposed) return;
    restaurants = catalog.restaurants;
    promotions = catalog.promotions;
    notifyListeners();
  }

  /// Sobrescribe los tiempos de espera locales con los de la fila compartida.
  void _applySharedQueues() {
    if (_sharedQueues.isEmpty) return;
    restaurants = restaurants.map((r) {
      final queue = _sharedQueues[r.id];
      if (queue == null) return r;
      return r.copyWith(
        waitMinutes: queue.waitMinutes,
        peopleWaiting: queue.peopleWaiting,
        queueStatus: queue.queueStatus,
      );
    }).toList();
  }

  double _haversine(double lat, double lng) {
    const earth = 6371000.0;
    final p1 = userLatitude * 0.017453292519943295;
    final p2 = lat * 0.017453292519943295;
    final dp = (lat - userLatitude) * 0.017453292519943295;
    final dl = (lng - userLongitude) * 0.017453292519943295;
    final a = sin(dp / 2) * sin(dp / 2) +
        cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2);
    return 2 * earth * asin(sqrt(a));
  }

  List<Restaurant> get nearbyRestaurants {
    var list = restaurants.toList();
    if (selectedCategory != null) {
      list = list.where((r) => r.category == selectedCategory).toList();
    }
    if (selectedZone != null && selectedZone != 'Todas') {
      final zone = selectedZone!.toLowerCase();
      list = list.where((r) {
        final loc = r.location.toLowerCase();
        if (zone == 'centro') {
          return loc.contains('centro') ||
              loc.contains('santa luc') ||
              loc.contains('santa ana') ||
              loc.contains('plaza grande') ||
              loc.contains('calle 47');
        }
        if (zone == 'montejo') {
          return loc.contains('montejo') || loc.contains('itzimná');
        }
        if (zone == 'norte') {
          return loc.contains('norte') ||
              loc.contains('francisco de montejo') ||
              loc.contains('plaza américas');
        }
        return loc.contains(zone);
      }).toList();
    }
    if (searchQuery.trim().isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list
          .where(
            (r) =>
                r.name.toLowerCase().contains(q) ||
                r.category.toLowerCase().contains(q) ||
                r.subcategory.toLowerCase().contains(q) ||
                r.location.toLowerCase().contains(q) ||
                r.tags.any((t) => t.toLowerCase().contains(q)),
          )
          .toList();
    }
    if (sort == RestaurantSort.wait) {
      list.sort((a, b) => a.waitMinutes.compareTo(b.waitMinutes));
    } else if (sort == RestaurantSort.rating) {
      list.sort((a, b) => b.rating.compareTo(a.rating));
    } else {
      // Por defecto: del más cercano al más lejano (desde el GPS del usuario).
      list.sort((a, b) => _haversine(a.latitude, a.longitude)
          .compareTo(_haversine(b.latitude, b.longitude)));
    }
    return list;
  }

  List<Restaurant> get shortestWait {
    final list = List<Restaurant>.from(restaurants)
      ..sort((a, b) => a.waitMinutes.compareTo(b.waitMinutes));
    return list.take(6).toList();
  }

  List<Restaurant> get topRated {
    final list = List<Restaurant>.from(restaurants)
      ..sort((a, b) => b.rating.compareTo(a.rating));
    return list.take(8).toList();
  }

  Restaurant? restaurantById(String id) {
    try {
      return restaurants.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }

  void setBottomIndex(int index) {
    bottomIndex = index;
    notifyListeners();
  }

  void setCategory(String? category) {
    selectedCategory = selectedCategory == category ? null : category;
    notifyListeners();
  }

  void setZone(String? zone) {
    // Tocar la zona activa (o "Todas") la quita.
    selectedZone = (zone == 'Todas' || selectedZone == zone) ? null : zone;
    notifyListeners();
  }

  /// Orden de la lista principal.
  void setSort(RestaurantSort value) {
    sort = value;
    notifyListeners();
  }

  /// Quitar todos los filtros (botón "Limpiar" del panel de filtros).
  void clearFilters() {
    selectedCategory = null;
    selectedZone = null;
    searchQuery = '';
    sort = RestaurantSort.distance;
    notifyListeners();
  }

  /// Categorías reales del catálogo (desde la base de datos o el embebido).
  List<String> get categories {
    final names = <String>{};
    for (final r in restaurants) {
      if (r.category.trim().isNotEmpty) names.add(r.category);
    }
    final sorted = names.toList()..sort();
    return sorted;
  }

  /// `true` si hay algún filtro activo (para mostrar "Limpiar").
  bool get hasFilters =>
      selectedCategory != null ||
      selectedZone != null ||
      searchQuery.trim().isNotEmpty ||
      sort != RestaurantSort.distance;

  void setSearch(String value) {
    searchQuery = value;
    notifyListeners();
  }

  void markNotificationsRead() {
    if (_canPersist) {
      _turnRepository.markAllNotificationsRead(_uid!);
      // El stream refresca la lista; se actualiza también en local para que
      // la respuesta visual sea inmediata.
    }
    notifications =
        notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
  }

  void markNotificationRead(String id) {
    if (_canPersist) _turnRepository.markNotificationRead(_uid!, id);
    notifications = notifications
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    notifyListeners();
  }

  Future<void> joinQueue({
    required Restaurant restaurant,
    required int partySize,
  }) async {
    final now = DateTime.now();
    final turnNumber = '#${(20 + _random.nextInt(30)).toString().padLeft(3, '0')}';

    // Con fila compartida la posición es la real (te unes al final de la
    // fila); sin ella se mantiene la estimación de demostración.
    final position = _usesSharedQueues
        ? restaurant.peopleWaiting + 1
        : max(3, restaurant.peopleWaiting - _random.nextInt(3));
    final total = max(position, restaurant.peopleWaiting + 1);

    final turn = Turn(
      id: 't_${now.millisecondsSinceEpoch}',
      restaurantId: restaurant.id,
      restaurantName: restaurant.name,
      restaurantImage: restaurant.imageUrl,
      restaurantAddress: restaurant.location,
      turnNumber: turnNumber,
      partySize: partySize,
      position: position,
      totalInQueue: total,
      estimatedMinutes: restaurant.waitMinutes,
      status: TurnStatus.waiting,
      joinedAt: now,
      lastUpdated: now,
      latitude: restaurant.latitude,
      longitude: restaurant.longitude,
    );

    activeTurn = turn;

    // Escrituras "fire-and-forget": sin red, Firestore encola la escritura y
    // el `snapshots()` la refleja en cuanto haya conexión. No se `await`ea
    // para no bloquear la UI (una escritura offline no terminaría jamás).
    if (_canPersist) {
      _persist(_turnRepository.saveActiveTurn(_uid!, turn));
    }
    _persist(_queueRepository?.addParty(restaurant.id, partySize));

    _addNotification(
      title: 'Te uniste a la fila',
      body:
          'Tu turno es $turnNumber en ${restaurant.name}. Posición $position de $total.',
      type: NotificationType.turn,
      icon: 'confirmation_number',
    );

    _startTurnSimulation();
    notifyListeners();
  }

  void cancelActiveTurn() {
    if (activeTurn == null) return;
    final cancelled = activeTurn!.copyWith(
      status: TurnStatus.cancelled,
      lastUpdated: DateTime.now(),
      waitDurationMinutes:
          DateTime.now().difference(activeTurn!.joinedAt).inMinutes,
    );
    final restaurantId = cancelled.restaurantId;
    final partySize = cancelled.partySize;

    history = [cancelled, ...history];
    activeTurn = null;
    _queueTimer?.cancel();

    if (_canPersist) {
      _persist(_turnRepository.saveToHistory(_uid!, cancelled));
      _persist(_turnRepository.clearActiveTurn(_uid!));
    }
    _persist(_queueRepository?.removeParty(restaurantId, partySize));

    _addNotification(
      title: 'Turno cancelado',
      body: 'Cancelaste tu turno en ${cancelled.restaurantName}.',
      type: NotificationType.system,
      icon: 'cancel',
    );
    notifyListeners();
  }

  void simulateStatus(TurnStatus status) {
    if (activeTurn == null) return;
    final updated = activeTurn!.copyWith(
      status: status,
      lastUpdated: DateTime.now(),
      estimatedMinutes:
          status == TurnStatus.called ? 0 : activeTurn!.estimatedMinutes,
      position: status == TurnStatus.called ? 1 : activeTurn!.position,
    );
    activeTurn = updated;

    if (status == TurnStatus.attended || status == TurnStatus.noShow) {
      final done = updated.copyWith(
        waitDurationMinutes:
            DateTime.now().difference(updated.joinedAt).inMinutes,
      );
      history = [done, ...history];
      activeTurn = null;
      _queueTimer?.cancel();

      if (_canPersist) {
        _persist(_turnRepository.saveToHistory(_uid!, done));
        _persist(_turnRepository.clearActiveTurn(_uid!));
      }
      _persist(
        _queueRepository?.removeParty(done.restaurantId, done.partySize),
      );
    } else if (_canPersist) {
      _persist(_turnRepository.saveActiveTurn(_uid!, updated));
    }

    notifyListeners();
  }

  /// Ignora errores de escritura (sin red, reglas): el reintento lo hace el
  /// propio Firestore con su caché offline.
  void _persist(Future<void>? future) {
    future?.catchError((Object _) {});
  }

  void _startTurnSimulation() {
    _queueTimer?.cancel();
    _queueTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (activeTurn == null || !activeTurn!.status.isActive) {
        _queueTimer?.cancel();
        return;
      }

      var turn = activeTurn!;
      var position = turn.position;
      var total = turn.totalInQueue;
      var minutes = turn.estimatedMinutes;
      var status = turn.status;

      // Con fila compartida los números salen de Firestore: lo que ve el
      // usuario es exactamente lo que ven los demás.
      final shared = _sharedQueues[turn.restaurantId];
      if (_usesSharedQueues && shared != null) {
        final newPosition = max(1, shared.peopleWaiting);
        final newMinutes = shared.waitMinutes;
        if (newPosition != position || newMinutes != minutes) {
          final advanced = newPosition < position;
          position = newPosition;
          total = max(position, shared.peopleWaiting + 1);
          minutes = newMinutes;

          if (position == 1 && status != TurnStatus.called) {
            status = TurnStatus.called;
            minutes = 0;
            _addNotification(
              title: '¡Ya puedes pasar!',
              body: 'El restaurante está listo para recibirte',
              type: NotificationType.turn,
              icon: 'check_circle',
            );
          } else if (position <= 3 && status == TurnStatus.waiting) {
            status = TurnStatus.upcoming;
            _addNotification(
              title: '¡Prepárate!',
              body:
                  'Tu turno está próximo. Tiempo estimado: $minutes minutos',
              type: NotificationType.turn,
              icon: 'notifications_active',
            );
          } else if (advanced) {
            _addNotification(
              title: '¡Tu turno está avanzando!',
              body: 'Ahora estás en la posición $position de $total',
              type: NotificationType.turn,
              icon: 'trending_up',
            );
          }
          // Ya llamado: no se muestra estimación.
          if (status == TurnStatus.called) minutes = 0;
        }
      } else if (position > 1 && _random.nextBool()) {
        // Modo demo: avance aleatorio de la fila.
        position -= 1;
        total = max(position, total - 1);
        minutes = max(3, minutes - (3 + _random.nextInt(5)));

        if (position <= 3 && status == TurnStatus.waiting) {
          status = TurnStatus.upcoming;
          _addNotification(
            title: '¡Prepárate!',
            body:
                'Tu turno está próximo. Tiempo estimado: $minutes minutos',
            type: NotificationType.turn,
            icon: 'notifications_active',
          );
        } else if (position == 1 && status == TurnStatus.upcoming) {
          status = TurnStatus.called;
          minutes = 0;
          _addNotification(
            title: '¡Ya puedes pasar!',
            body: 'El restaurante está listo para recibirte',
            type: NotificationType.turn,
            icon: 'check_circle',
          );
        } else {
          _addNotification(
            title: '¡Tu turno está avanzando!',
            body: 'Ahora estás en la posición $position de $total',
            type: NotificationType.turn,
            icon: 'trending_up',
          );
        }
      } else {
        // Modo demo: la estimación fluctúa un poco.
        minutes = max(2, minutes + (_random.nextInt(3) - 1));
      }

      final updated = turn.copyWith(
        position: position,
        totalInQueue: total,
        estimatedMinutes: minutes,
        status: status,
        lastUpdated: DateTime.now(),
      );
      activeTurn = updated;
      // El avance también se guarda: si la app se reinicia, el turno activo
      // en Firestore continúa donde quedó.
      if (_canPersist) _persist(_turnRepository.saveActiveTurn(_uid!, updated));
      notifyListeners();
    });
  }

  void _startRestaurantFluctuations() {
    _restaurantTimer?.cancel();
    _restaurantTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      restaurants = restaurants.map((r) {
        if (r.queueStatus == QueueStatus.closed) return r;
        final waitDelta = _random.nextInt(5) - 2;
        final peopleDelta = _random.nextInt(3) - 1;
        final wait = max(5, r.waitMinutes + waitDelta);
        final people = max(1, r.peopleWaiting + peopleDelta);
        final status = wait > 40 ? QueueStatus.busy : QueueStatus.open;
        return r.copyWith(
          waitMinutes: wait,
          peopleWaiting: people,
          queueStatus: status,
        );
      }).toList();
      notifyListeners();
    });
  }

  void _addNotification({
    required String title,
    required String body,
    required NotificationType type,
    required String icon,
  }) {
    final notification = AppNotification(
      id: 'n_${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(9999)}',
      title: title,
      body: body,
      time: DateTime.now(),
      type: type,
      isRead: false,
      icon: icon,
    );

    notifications = [notification, ...notifications];

    // Con sesión se guarda en `users/{uid}/notifications` y el stream la
    // reentrega; el prepend local hace que aparezca al instante.
    if (_canPersist) {
      _persist(_turnRepository.saveNotification(_uid!, notification));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _queueTimer?.cancel();
    _restaurantTimer?.cancel();
    _queuesSub?.cancel();
    _activeTurnSub?.cancel();
    _historySub?.cancel();
    _notificationsSub?.cancel();
    _favoritesSub?.cancel();
    super.dispose();
  }
}
