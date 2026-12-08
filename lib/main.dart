import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/di/service_locator.dart';
import 'core/navigation/app_router.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/catalog_repository.dart';
import 'data/repositories/favorites_repository.dart';
import 'data/repositories/firestore_catalog_repository.dart';
import 'data/repositories/firestore_favorites_repository.dart';
import 'data/repositories/firestore_queue_repository.dart';
import 'data/repositories/firestore_turn_repository.dart';
import 'data/repositories/queue_repository.dart';
import 'data/repositories/turn_repository.dart';
import 'firebase_options.dart';
import 'services/location_service.dart';
import 'state/app_state.dart';
import 'state/auth_viewmodel.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // Inicialización de Firebase (opciones generadas por FlutterFire CLI).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Punto 2 de la rúbrica: almacenamiento offline. Firestore conserva una
  // caché local de los documentos leídos y encola las escrituras mientras no
  // hay red, sincronizando automáticamente al recuperar conexión.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // Punto 4 de la rúbrica: inyección de dependencias con get_it.
  setupServiceLocator();

  // Punto 7 de la rúbrica: permisos en tiempo de ejecución (ubicación).
  // Puntos 1/2/3: datos reales en Firestore con respaldo local.
  runApp(
    TuTurnoApp(
      locationService: LocationService(),
      turnRepository: FirestoreTurnRepository(),
      queueRepository: FirestoreQueueRepository(),
      catalogRepository: FirestoreCatalogRepository(),
      favoritesRepository: FirestoreFavoritesRepository(),
    ),
  );
}

class TuTurnoApp extends StatefulWidget {
  const TuTurnoApp({
    super.key,
    this.authRepository,
    this.locationService,
    this.turnRepository,
    this.queueRepository,
    this.catalogRepository,
    this.favoritesRepository,
  });

  /// Permite inyectar un repositorio falso en las pruebas de widgets
  /// (nunca se toca Firebase en los tests).
  final AuthRepository? authRepository;

  /// Permite inyectar un servicio de ubicación falso (o nulo en los tests,
  /// donde no hay permisos que pedir).
  final LocationService? locationService;

  /// Datos de turnos/historial/notificaciones. `null` = memoria local.
  final TurnRepository? turnRepository;

  /// Filas compartidas. `null` = sin datos compartidos (modo demo).
  final QueueRepository? queueRepository;

  /// Catálogo de restaurantes. `null` = catálogo embebido.
  final CatalogRepository? catalogRepository;

  /// Restaurantes favoritos. `null` = memoria local.
  final FavoritesRepository? favoritesRepository;

  @override
  State<TuTurnoApp> createState() => _TuTurnoAppState();
}

class _TuTurnoAppState extends State<TuTurnoApp> {
  late final AuthViewModel _authViewModel;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    // Se registra también en el service locator para que el resto de la capa
    // de datos (y los tests) resuelva la misma instancia.
    setupServiceLocator(authRepository: widget.authRepository);
    _authViewModel = locator<AuthViewModel>();
    // Punto 4 de la rúbrica: enrutamiento declarativo con go_router.
    _router = createAppRouter(authViewModel: _authViewModel);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          // Sin repositorios ni LocationService en los tests: la app usa
          // memoria local y no pide permisos.
          create: (_) => AppState(
            locationService: widget.locationService,
            turnRepository: widget.turnRepository,
            queueRepository: widget.queueRepository,
            catalogRepository: widget.catalogRepository,
            favoritesRepository: widget.favoritesRepository,
          ),
        ),
        ChangeNotifierProvider<AuthViewModel>.value(value: _authViewModel),
      ],
      child: _SessionBinder(child: _TuTurnoApp(router: _router)),
    );
  }
}

class _TuTurnoApp extends StatelessWidget {
  const _TuTurnoApp({required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Tu Turno',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      color: AppColors.primary,
    );
  }
}

/// Sincroniza la sesión de Firebase con el estado global de la app
/// (saludo del inicio, perfil y cierre de sesión).
class _SessionBinder extends StatefulWidget {
  const _SessionBinder({required this.child});

  final Widget child;

  @override
  State<_SessionBinder> createState() => _SessionBinderState();
}

class _SessionBinderState extends State<_SessionBinder> {
  late final AuthViewModel _auth;
  late final AppState _appState;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthViewModel>();
    _appState = context.read<AppState>();
    // El primer frame se está construyendo: se aplican los valores sin
    // notificar, porque los widgets todavía leerán este estado en su build.
    _appState.applyAuthUser(_auth.user, notify: false);
    _appState.bindUser(_auth.user?.uid, notify: false);
    _auth.addListener(_sync);
    // Punto 7 de la rúbrica: se pide el permiso de ubicación después del
    // primer frame (no dentro de build) para no bloquear el arranque.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _appState.initLocation();
    });
  }

  void _sync() {
    if (!mounted) return;
    // Si llega una notificación durante la fase de construcción del framework
    // se difiere al final del frame (prohibido notificar dentro del build).
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applySession();
      });
      return;
    }
    _applySession();
  }

  void _applySession() {
    // Se usa el perfil de Firestore (con respaldo a Auth): así una edición
    // del perfil se refleja al instante en el saludo y en la pantalla de
    // Perfil, aunque Firebase Auth no emita un nuevo evento de sesión.
    _appState.applyAuthUser(_auth.profile ?? _auth.user);
    // Vincula/desvincula los repositorios de Firestore según la sesión.
    _appState.bindUser(_auth.user?.uid);
  }

  @override
  void dispose() {
    _auth.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
