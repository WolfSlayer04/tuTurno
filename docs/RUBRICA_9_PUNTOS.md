# Tu Turno — Arquitectura de software y cumplimiento de la rúbrica

**Proyecto:** Tu Turno — filas virtuales para restaurantes de Mérida, Yucatán  
**Equipo:** Equipo 3  
**Universidad:** Universidad Tecnológica Metropolitana (UTM)  
**Grupo:** 10C IDGS  
**Versión documentada:** `1.2.0+2` (versionCode 2)  
**Fecha:** diciembre de 2026  
**Repositorio:** <https://github.com/WolfSlayer04/tuTurno>  
**APK de distribución:** [`releases/TuTurno-v1.2.0.apk`](../releases/TuTurno-v1.2.0.apk)

> Este documento explica, con evidencia tomada del código real, cómo Tu Turno
> cubre los nueve puntos de la rúbrica: arquitectura, almacenamiento y offline,
> consumo de APIs, theming/UI/DI/rutas, seguridad y OWASP, testing, permisos,
> versiones y liberaciones.

---

## Índice

0. [Resumen ejecutivo](#0-resumen-ejecutivo)
1. [Arquitectura de software](#1-arquitectura-de-software)
2. [Almacenamiento, base de datos y offline](#2-almacenamiento-base-de-datos-y-offline)
3. [Consumo de APIs, networking y protocolos](#3-consumo-de-apis-networking-y-protocolos)
4. [Theming, UI, DI, rutas, componentes, servicios y repositorios](#4-theming-ui-di-rutas-componentes-servicios-y-repositorios)
5. [Código seguro, Firebase Login y OWASP Mobile Top 10](#5-código-seguro-firebase-login-y-owasp-mobile-top-10)
6. [Testing: unitarias, widgets e integración](#6-testing-unitarias-widgets-e-integración)
7. [Permisos](#7-permisos)
8. [Estrategia de versiones](#8-estrategia-de-versiones)
9. [Liberaciones: APK firmado y App Bundle](#9-liberaciones-apk-firmado-y-app-bundle)
10. [Anexos](#10-anexos)

---

## 0. Resumen ejecutivo

Tu Turno es una aplicación **Flutter** para unirse a filas virtuales de
restaurantes. El usuario consulta restaurantes cercanos, ve el tiempo de espera
real de la fila, se une, sigue su posición en vivo y recibe notificaciones
mientras aprovecha su tiempo.

La app no es un prototipo con listas estáticas: el catálogo, los turnos, las
notificaciones, los favoritos y las filas compartidas viven en **Cloud
Firestore**, con **persistencia offline** y un catálogo embebido de respaldo.
La autenticación es real con **Firebase Authentication** (correo/contraseña y
Google). La navegación es declarativa con **go_router**, la inyección de
dependencias usa **get_it** y el estado se gestiona con **provider +
ChangeNotifier** siguiendo **MVVM**.

### Cumplimiento de los nueve puntos

| # | Punto de la rúbrica | Evidencia principal | Estado |
|---|---------------------|---------------------|--------|
| 1 | Arquitectura de software (provider, MVVM, BLoC, etc.) | Capas UI → estado → repositorio → datos; `provider`, `AuthViewModel`, `AppState`, `get_it`, `go_router` | ✅ |
| 2 | Almacenamiento, BD y offline | Firestore + caché offline ilimitada + catálogo embebido + repositorios en memoria para tests | ✅ |
| 3 | Consumo de APIs, networking y protocolos | Firebase Auth/Firestore, OSRM REST/JSON, tiles OpenStreetMap, HTTPS/TLS | ✅ |
| 4 | Theming, widgets, DI, rutas, componentes, servicios y repositorios | Material 3, tokens de color/tipografía, 13 widgets, 14 pantallas, 5 contratos de repositorio | ✅ |
| 5 | Código seguro, Firebase Login y OWASP Mobile Top 10 | Reglas Firestore, validadores, keystore, R8, HTTPS estricto, `allowBackup=false` | ✅ |
| 6 | Testing: unitarias, widgets e integración | 67 pruebas en 10 archivos (unitarias + widgets + navegación), prueba de integración incluida | ✅ |
| 7 | Permisos | `permission_handler` + `geolocator`, permisos en `AndroidManifest.xml` e `Info.plist`, degradación segura | ✅ |
| 8 | Versiones | SemVer `MAJOR.MINOR.PATCH+build`, `CHANGELOG.md`, tags y CI | ✅ |
| 9 | Liberaciones | APK firmado con keystore propio, verificado con `apksigner`, publicado en `releases/` | ✅ |

### Cifras del proyecto

| Métrica | Valor |
|---------|-------|
| Pantallas de usuario | 15 (+ shell de 4 pestañas) |
| Widgets reutilizables | 13 |
| Contratos de repositorio | 5 |
| Implementaciones de repositorio | 7 (Firestore + memoria) |
| Pruebas automatizadas | **67** en 10 archivos y 19 grupos |
| Análisis estático | `flutter analyze` → **No issues found** |
| APK de release | **53.8 MB**, firmado y verificado |
| `minSdk` / `targetSdk` / `compileSdk` | 24 / 36 / 36 |
| Versión | `1.2.0+2` |
| Firebase | proyecto `tuturno-f6ea9` |

---

## 1. Arquitectura de software

### 1.1 Vista de capas

Tu Turno aplica una arquitectura **en capas con inversión de dependencias**:

```text
┌──────────────────────────────────────────────────────────────┐
│  PRESENTACIÓN (View)                                         │
│  lib/screens/*  ·  lib/widgets/*                             │
│  context.watch / context.read / Consumer                     │
└───────────────────────────┬──────────────────────────────────┘
                            │  llama métodos y escucha estado
┌───────────────────────────▼──────────────────────────────────┐
│  ESTADO (ViewModel / Store)                                  │
│  AuthViewModel (sesión y perfil)                             │
│  AppState (catálogo, filtros, turno, favoritos, ubicación)   │
│  ChangeNotifier + streams                                    │
└───────────────────────────┬──────────────────────────────────┘
                            │  depende solo de interfaces
┌───────────────────────────▼──────────────────────────────────┐
│  DOMINIO (contratos)                                         │
│  AuthRepository · TurnRepository · QueueRepository           │
│  CatalogRepository · FavoritesRepository                     │
└───────────────────────────┬──────────────────────────────────┘
                            │  implementaciones intercambiables
┌───────────────────────────▼──────────────────────────────────┐
│  DATOS                                                       │
│  FirebaseAuthRepository · Firestore*Repository               │
│  InMemoryTurnRepository · InMemoryFavoritesRepository        │
└───────────────────────────┬──────────────────────────────────┘
                            │
┌───────────────────────────▼──────────────────────────────────┐
│  INFRAESTRUCTURA                                             │
│  Firebase Auth · Cloud Firestore · OSRM · OpenStreetMap      │
│  Catálogo embebido de respaldo · GPS del dispositivo         │
└──────────────────────────────────────────────────────────────┘
```

La regla de oro: **la UI nunca importa `cloud_firestore` ni
`firebase_auth`**. Solo conoce los ViewModels y los modelos puros. Eso permite
probar toda la app con repositorios falsos y cambiar el backend sin tocar las
pantallas.

### 1.2 Provider: estado reactivo inyectado en el árbol

`provider` se usa como mecanismo de **inyección y observación** del estado.
En `lib/main.dart` se montan dos `ChangeNotifier`:

```dart
return MultiProvider(
  providers: [
    ChangeNotifierProvider(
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
```

En las pantallas se consume con `context.watch<T>()` (reconstruye al cambiar)
o `context.read<T>()` (solo invoca métodos). Ejemplo real de `HomeScreen`:

```dart
final appState = context.watch<AppState>();
final auth = context.watch<AuthViewModel>();
```

Ventajas en este proyecto:

* no hay estado global mutable suelto ni *singletons* de UI;
* `provider` se integra de forma natural con `ChangeNotifier` y con
  `go_router` (`refreshListenable`);
* los tests pueden inyectar un `AppState` con repositorios en memoria sin
  levantar Firebase.

### 1.3 MVVM aplicado

| Rol MVVM | En Tu Turno | Responsabilidad |
|----------|-------------|-----------------|
| **Model** | `lib/models/*`, `lib/data/repositories/*` | Datos puros y acceso a la base de datos |
| **ViewModel** | `lib/state/auth_viewmodel.dart`, `lib/state/app_state.dart` | Estado de la vista, reglas de presentación, llamadas a repositorios |
| **View** | `lib/screens/*`, `lib/widgets/*` | Render y gestos; no contiene lógica de negocio |
| **Router** | `lib/core/navigation/app_router.dart` | Navegación declarativa y guard de sesión |
| **DI** | `lib/core/di/service_locator.dart` | Composición de repositorios y ViewModels |

**Ejemplo de flujo MVVM — editar perfil:**

1. La **View** (`EditProfileScreen`) valida el formulario con `Validators` y
   llama a `auth.updateProfile(updates)`.
2. El **ViewModel** (`AuthViewModel`) ejecuta la operación, publica
   `AuthStatus.loading`, y si tiene éxito actualiza `_profile` de forma
   optimista.
3. El **Model** (`FirebaseAuthRepository`) escribe en
   `users/{uid}` y refleja nombre/foto en Firebase Auth.
4. El stream `watchProfile` vuelve a emitir el documento y el ViewModel
   notifica a la UI, que se reconstruye con los datos confirmados por la base
   de datos.

```dart
Future<bool> updateProfile(AppUser updates) async {
  final ok = await _execute(() => _repository.updateProfile(updates));
  if (ok) {
    _profile = updates; // actualización optimista
    notifyListeners();
  }
  return ok;
}
```

### 1.4 ¿Y BLoC?

La rúbrica menciona BLoC como una opción. En Tu Turno **no se usa la librería
`bloc`**; se implementó **MVVM reactivo con `ChangeNotifier` + streams**,
equivalente en intención:

| Concepto BLoC | Equivalente en Tu Turno |
|---------------|--------------------------|
| Evento | Método público del ViewModel (`signInWithEmail`, `joinQueue`, `toggleFavorite`) |
| Estado | Propiedades observables + `notifyListeners()` |
| `Stream<State>` | `ChangeNotifier` y `StreamSubscription` sobre Firestore |
| `BlocProvider` | `ChangeNotifierProvider` de `provider` |
| `BlocBuilder` | `context.watch<T>()` / `Consumer<T>` |

La decisión fue deliberada: para el tamaño del proyecto, `ChangeNotifier`
reduce el *boilerplate* (no hay que declarar eventos y estados por cada
acción), se integra directamente con `provider` y con `go_router`, y mantiene
la misma separación View / ViewModel / Model. La arquitectura no impediría
migrar a BLoC: bastaría con envolver cada ViewModel en un `Bloc` y convertir
sus métodos en eventos.

### 1.5 Repositorios e inversión de dependencias

Cada área de datos tiene un **contrato abstracto** y al menos dos
implementaciones. Ejemplo (`lib/data/repositories/turn_repository.dart`):

```dart
abstract class TurnRepository {
  Stream<Turn?> watchActiveTurn(String uid);
  Stream<List<Turn>> watchHistory(String uid);
  Stream<List<AppNotification>> watchNotifications(String uid);
  Future<void> saveActiveTurn(String uid, Turn turn);
  Future<void> clearActiveTurn(String uid);
  Future<void> saveToHistory(String uid, Turn turn);
  Future<void> saveNotification(String uid, AppNotification notification);
  Future<void> markNotificationRead(String uid, String id);
  Future<void> markAllNotificationsRead(String uid);
}
```

| Contrato | Producción | Pruebas / demo |
|----------|------------|----------------|
| `AuthRepository` | `FirebaseAuthRepository` | `FakeAuthRepository` (`test/fakes/`) |
| `TurnRepository` | `FirestoreTurnRepository` | `InMemoryTurnRepository` |
| `QueueRepository` | `FirestoreQueueRepository` | `null` → simulación local |
| `CatalogRepository` | `FirestoreCatalogRepository` | `null` → catálogo embebido |
| `FavoritesRepository` | `FirestoreFavoritesRepository` | `InMemoryFavoritesRepository` |

Esto aplica el **principio de inversión de dependencias (DIP)** de SOLID: los
módulos de alto nivel (ViewModels) dependen de abstracciones, no de Firebase.

### 1.6 Inyección de dependencias con get_it

`lib/core/di/service_locator.dart` registra la cadena
**repositorio → ViewModel → UI**:

```dart
void setupServiceLocator({AuthRepository? authRepository}) {
  if (locator.isRegistered<AuthRepository>()) {
    locator.unregister<AuthRepository>();
    locator.unregister<AuthViewModel>();
  }
  locator.registerSingleton<AuthRepository>(
    authRepository ?? FirebaseAuthRepository(),
  );
  locator.registerLazySingleton<AuthViewModel>(
    () => AuthViewModel(locator<AuthRepository>()),
  );
}
```

Además de `get_it`, `TuTurnoApp` recibe sus dependencias por **constructor**
(`authRepository`, `locationService`, `turnRepository`, `queueRepository`,
`catalogRepository`, `favoritesRepository`). Eso es lo que permite que
`test/widget_test.dart` monte la app con `FakeAuthRepository` y sin permisos.

### 1.7 Navegación declarativa con go_router

`lib/core/navigation/app_router.dart` define todas las rutas y un **guard de
sesión**:

```dart
redirect: (context, state) {
  final location = state.matchedLocation;
  final signedIn = authViewModel.isAuthenticated;
  final isAuthRoute = location == '/login' || location == '/register';

  if (!signedIn && !isAuthRoute && location != '/welcome') return '/login';
  if (signedIn && (isAuthRoute || location == '/welcome')) return '/home';
  return null;
},
```

El shell principal usa `StatefulShellRoute.indexedStack`, que conserva el
estado de cada pestaña (Inicio, Explorar, Mi turno, Perfil). Las pantallas de
detalle se apilan con `context.push()` y se cierran con `context.pop()`.

### 1.8 Flujo completo de datos: unirse a una fila

```text
Usuario toca "Unirme a la fila"
        │
        ▼
ConfirmTurnScreen  ──►  AppState.joinQueue(restaurant, partySize)
        │                        │
        │                        ├─► TurnRepository.saveActiveTurn(uid, turn)
        │                        ├─► QueueRepository.addParty(restaurantId, partySize)
        │                        └─► TurnRepository.saveNotification(...)
        │                        │
        │                        ▼
        │                 Firestore (transacción en queues/{id})
        │                        │
        │                        ▼
        │                 snapshots() de queues y users/{uid}
        │                        │
        ▼                        ▼
UI se reconstruye  ◄──  AppState.notifyListeners()
```

* La **posición** sale de `queues/{restaurantId}` (fila compartida real).
* El **tiempo de espera** se deriva de las personas (`QueueState.waitFor`).
* El **turno activo** se guarda en `users/{uid}/turns/current`; si la app se
  reinicia, se recupera desde Firestore.
* Las **notificaciones** se guardan en `users/{uid}/notifications`.

### 1.9 Estructura de carpetas

```text
lib/
├── main.dart                    # arranque, Firebase, providers, sesión
├── firebase_options.dart        # configuración generada por FlutterFire
├── core/
│   ├── di/service_locator.dart  # get_it
│   ├── navigation/app_router.dart
│   ├── errors/auth_error_message.dart
│   └── utils/validators.dart
├── data/
│   ├── mock_data.dart           # datos demo y respaldo
│   ├── restaurants_catalog.dart # catálogo embebido (60 restaurantes)
│   └── repositories/            # contratos + Firestore + memoria
├── models/                      # AppUser, Restaurant, Turn, QueueState…
├── screens/                     # 14 pantallas
├── services/                    # LocationService, RouteService
├── state/                       # AuthViewModel, AppState
├── theme/                       # colores, radios, ThemeData
└── widgets/                     # 13 componentes reutilizables
```

### 1.10 Decisiones y trade-offs

| Decisión | Alternativa descartada | Motivo |
|----------|------------------------|--------|
| MVVM + `ChangeNotifier` | BLoC / Riverpod | Menos *boilerplate* para el tamaño del proyecto; integración directa con `provider` y `go_router` |
| `go_router` | `Navigator` 1.0 | Rutas tipadas, guard de sesión y deep links |
| Firestore | API REST propia + MySQL | Backend administrado, tiempo real, offline y reglas de seguridad sin servidor |
| Repositorios abstractos | Llamadas directas a Firebase | Testabilidad y bajo acoplamiento |
| Catálogo embebido de respaldo | Solo red | La app nunca se queda vacía sin conexión |
| `get_it` + constructor | Solo `InheritedWidget` | Composición explícita y reemplazo en tests |

---

## 2. Almacenamiento, base de datos y offline

### 2.1 Mapa de almacenamiento

| Necesidad | Solución usada | Dónde |
|-----------|----------------|-------|
| Datos compartidos y en tiempo real | **Cloud Firestore** | `users/{uid}/**`, `queues/{id}`, `restaurants/{id}`, `promotions/{id}` |
| Persistencia sin conexión | **Caché offline de Firestore** | `main.dart` (`persistenceEnabled`, caché ilimitada) |
| Catálogo disponible desde el primer arranque | **Catálogo embebido** en Dart | `lib/data/restaurants_catalog.dart` |
| Datos de demo / tests | **Repositorios en memoria** | `InMemoryTurnRepository`, `InMemoryFavoritesRepository`, `FakeAuthRepository` |
| Secretos y contraseñas | **No se almacenan en el cliente** | Firebase Auth gestiona la sesión y los tokens |
| Preferencias locales | No se usan | Se evita guardar estado sensible o duplicado |

> **¿Por qué no Hive, SQLite o MySQL?** Firestore ya resuelve persistencia,
> sincronización, tiempo real, consultas y reglas de acceso. Añadir una base
> local (Hive/sqflite) duplicaría la fuente de verdad y obligaría a escribir
> lógica de reconciliación. Para el alcance académico, la caché offline de
> Firestore + el catálogo embebido cubren el requisito sin complejidad extra.
> MySQL no aplica a una app móvil sin backend propio; Firestore es el backend.

### 2.2 Esquema de Firestore

```text
users/{uid}
  ├── uid, email, displayName, photoUrl, phone, location
  ├── createdAt, updatedAt, lastLoginAt
  ├── turns/current                 turno activo
  ├── history/{turnId}              turnos terminados
  ├── notifications/{notificationId}
  └── favorites/{restaurantId}      restaurantes favoritos

queues/{restaurantId}
  └── restaurantId, peopleWaiting, waitMinutes, queueStatus, updatedAt

restaurants/{restaurantId}          catálogo (solo lectura desde la app)
promotions/{promotionId}            promociones (solo lectura desde la app)
```

**Perfil (`users/{uid}`):**

```json
{
  "uid": "AbC123…",
  "email": "ana@ejemplo.com",
  "displayName": "Ana López",
  "photoUrl": "https://…/ana.jpg",
  "phone": "9991234567",
  "location": "Centro, Mérida",
  "createdAt": "2026-11-30T18:00:00.000",
  "updatedAt": "2026-12-01T09:30:00.000",
  "lastLoginAt": "2026-12-01T09:30:00.000"
}
```

**Fila compartida (`queues/{restaurantId}`):**

```json
{
  "restaurantId": "r12",
  "peopleWaiting": 4,
  "waitMinutes": 16,
  "queueStatus": "open",
  "updatedAt": "2026-12-01T12:00:00.000"
}
```

`waitMinutes` **no es aleatorio**: se calcula con
`QueueState.waitFor(people) = max(5, people × 4)` y el estado pasa a `busy`
cuando la espera supera 40 minutos (`lib/models/queue_state.dart`).

**Favorito (`users/{uid}/favorites/{restaurantId}`):**

```json
{
  "restaurantId": "r12",
  "addedAt": "2026-12-01T12:05:00.000"
}
```

### 2.3 Offline-first

En `lib/main.dart`, antes de montar la app:

```dart
FirebaseFirestore.instance.settings = const Settings(
  persistenceEnabled: true,          // caché local en el dispositivo
  cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
);
```

Comportamiento resultante:

| Situación | Qué ocurre |
|-----------|------------|
| Hay red | Lecturas y escrituras van a Firestore; `snapshots()` actualiza la UI en tiempo real |
| Se pierde la red | Las lecturas salen de la caché local; las escrituras se **encolan** |
| Vuelve la red | Firestore sincroniza automáticamente la cola de escrituras |
| Primer arranque sin red | Se usa el catálogo embebido (`restaurants_catalog.dart`) |
| Firestore vacío o sin permisos | `FirestoreCatalogRepository` devuelve el catálogo embebido |
| Sin sesión | `AppState` conserva datos de demostración y no intenta persistir |

Las escrituras de turnos y notificaciones son *fire-and-forget*: no se
`await`ean para no bloquear la UI (una escritura offline no terminaría nunca).
Los errores se ignoran a propósito porque Firestore reintenta al reconectar:

```dart
void _persist(Future<void>? future) {
  future?.catchError((Object _) {});
}
```

### 2.4 Transacciones en la fila compartida

Dos usuarios pueden unirse al mismo tiempo. Para que el contador no se pise,
`FirestoreQueueRepository` usa una **transacción**:

```dart
return _db.runTransaction((transaction) async {
  final ref = _queues.doc(restaurantId);
  final snapshot = await transaction.get(ref);

  final current = snapshot.exists
      ? QueueState.fromMap(restaurantId, snapshot.data()!)
      : QueueState(/* fila vacía */);

  final people = (current.peopleWaiting + delta).clamp(0, 1000);
  final wait = QueueState.waitFor(people);
  final updated = QueueState(
    restaurantId: restaurantId,
    peopleWaiting: people,
    waitMinutes: wait,
    queueStatus: QueueState.statusFor(wait),
    updatedAt: DateTime.now(),
  );

  transaction.set(ref, updated.toMap());
});
```

Todos los clientes escuchan `queues.snapshots()`, así que el tiempo de espera
que ve un usuario es el mismo que ven los demás.

### 2.5 Serialización tolerante

Cada modelo implementa `toMap()` / `fromMap()` sin depender de Firebase:

* fechas en ISO-8601 (`toIso8601String`) y tolerancia a `Timestamp`;
* enteros que llegan como texto (formato REST de Firestore);
* campos ausentes con valores seguros;
* enums desconocidos con *fallback* (`NotificationType.system`,
  `QueueStatus.open`).

Esto se prueba en `test/models/serialization_test.dart` (11 pruebas) y en
`test/models/app_user_test.dart`.

### 2.6 Catálogo con respaldo local

`FirestoreCatalogRepository.load()`:

1. Lee `restaurants` (máximo 500) y `promotions` (máximo 200).
2. Si `restaurants` está vacía o falla la lectura, devuelve el catálogo
   embebido de 60 restaurantes y las promociones de `MockData`.

```dart
try {
  final restaurantsSnap = await _db.collection('restaurants').limit(500).get();
  final promotionsSnap = await _db.collection('promotions').limit(200).get();

  final restaurants = restaurantsSnap.docs
      .map((d) => Restaurant.fromMap(d.id, d.data()))
      .toList();

  if (restaurants.isEmpty) return _bundled();
  return Catalog(restaurants: restaurants, promotions: promotions);
} catch (_) {
  return _bundled();
}
```

### 2.7 Reglas de acceso a los datos

`firestore.rules` aplica **mínimo privilegio**:

| Ruta | Lectura | Escritura |
|------|---------|-----------|
| `users/{uid}/**` | solo el dueño | solo el dueño |
| `queues/{id}` | usuarios autenticados | usuarios autenticados (sin borrar) |
| `restaurants/{id}` | usuarios autenticados | denegada |
| `promotions/{id}` | usuarios autenticados | denegada |
| cualquier otra ruta | denegada | denegada |

El catálogo se siembra y edita con credenciales administrativas (CLI o
consola), no desde la app. Las reglas están desplegadas en el proyecto
`tuturno-f6ea9` (`firebase deploy --only firestore:rules`).

### 2.8 Siembra del catálogo

```bash
firebase login
dart run tool/seed_catalog.dart
```

El script sube 60 restaurantes, 6 promociones y 60 documentos de fila
iniciales. Es idempotente (upsert con `PATCH`).

### 2.9 Ciclo de vida de los datos de usuario

```text
Login  → AuthViewModel escucha authStateChanges()
       → _SessionBinder llama AppState.bindUser(uid)
       → AppState se suscribe a:
            watchActiveTurn(uid)
            watchHistory(uid)
            watchNotifications(uid)
            favorites.watch(uid)
Logout → unbindUser(): cancela suscripciones y restaura datos demo
```

Los streams se cancelan en `dispose()` para no dejar listeners vivos.

### 2.10 Límites y evolución

* No hay cifrado adicional a nivel de campo: Firestore cifra en tránsito y en
  reposo, y las reglas limitan el acceso. No se guardan contraseñas ni tokens
  en el dispositivo.
* Si en el futuro se necesita una base local relacional (por ejemplo, para
  reportes offline complejos), el contrato `TurnRepository` permitiría añadir
  una implementación con `sqflite` o Hive sin cambiar la UI.
* La caché offline de Firestore está pensada para datos de usuario; el
  catálogo embebido garantiza el primer arranque.

---

## 3. Consumo de APIs, networking y protocolos

### 3.1 Inventario de servicios externos

| Servicio | Uso | Protocolo | Endpoint |
|----------|-----|-----------|----------|
| **Firebase Authentication** | Login correo/contraseña y Google | HTTPS / TLS | SDK oficial |
| **Cloud Firestore** | Base de datos en tiempo real y offline | HTTPS / TLS (gRPC o WebChannel según plataforma) | SDK oficial |
| **OSRM** (Open Source Routing Machine) | Ruta a pie con pasos | REST sobre HTTPS, JSON | `https://router.project-osrm.org/route/v1/foot/...` |
| **OpenStreetMap** | Tiles del mapa | HTTPS, esquema XYZ | `https://tile.openstreetmap.org/{z}/{x}/{y}.png` |
| **Unsplash** | Imágenes de restaurantes | HTTPS | `https://images.unsplash.com/...` |
| **Google Maps** | Abrir ruta en la app externa | Intent / URL scheme | `https://www.google.com/maps/dir/?api=1&...` |
| **Google Sign-In** | Autenticación con cuenta Google | HTTPS / OAuth 2.0 | SDK oficial |

### 3.2 OSRM: ruta a pie

`lib/services/route_service.dart` construye la petición:

```dart
final url = Uri.parse(
  'https://router.project-osrm.org/route/v1/$profile/'
  '${from.longitude},${from.latitude};'
  '${to.longitude},${to.latitude}'
  '?overview=full&geometries=geojson&steps=true',
);

final response = await http.get(url).timeout(const Duration(seconds: 10));
```

Puntos importantes:

* **Timeout de 10 s** para no dejar la UI colgada.
* Se valida `statusCode == 200` y que `routes` no venga vacío.
* La geometría GeoJSON viene como `[longitud, latitud]`; se convierte a
  `LatLng(lat, lng)` en el orden correcto.
* Los pasos (`legs[].steps[]`) se traducen al español
  (`_instructionEs`, `_modifierEs`).
* **Fallback**: si falla la red o el parseo, se devuelve una línea recta
  calculada con la distancia de Haversine y una duración estimada a 1.3 m/s.
  La pantalla de ruta nunca se queda vacía.

Ejemplo de respuesta (resumida):

```json
{
  "routes": [{
    "distance": 842.3,
    "duration": 648.0,
    "geometry": {
      "type": "LineString",
      "coordinates": [[-89.6240, 20.9675], [-89.6235, 20.9680]]
    },
    "legs": [{
      "steps": [{
        "distance": 120.5,
        "duration": 92.7,
        "name": "Calle 60",
        "maneuver": { "type": "turn", "modifier": "right" }
      }]
    }]
  }]
}
```

### 3.3 OpenStreetMap: tiles del mapa

`ExploreScreen` y `MapRouteScreen` usan `flutter_map` con:

```dart
TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'com.tuturno.tu_turno',
),
```

El `userAgentPackageName` cumple la política de uso de tiles de OSM. El mapa
se centra en la ubicación real del usuario (o en Mérida si no hay permiso) y
dibuja marcadores y la polilínea de la ruta.

### 3.4 Firebase

* `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`
  en `main()`.
* Auth: `signInWithEmailAndPassword`, `createUserWithEmailAndPassword`,
  `GoogleAuthProvider.credential`, `sendPasswordResetEmail`, `signOut`.
* Firestore: `snapshots()` para tiempo real, `set(..., merge: true)` para
  perfiles, `runTransaction` para filas y `FieldValue.serverTimestamp()` para
  fechas del servidor.

### 3.5 Seguridad de transporte

| Medida | Implementación |
|--------|----------------|
| HTTPS obligatorio | Todos los endpoints son `https://` |
| Cleartext bloqueado | `android:usesCleartextTraffic="false"` |
| Configuración explícita | `android/app/src/main/res/xml/network_security_config.xml` |
| Anclas de confianza | Solo certificados del sistema |
| Sin *pinning* | Pendiente para una API propia (ver punto 5) |

```xml
<network-security-config>
  <base-config cleartextTrafficPermitted="false">
    <trust-anchors>
      <certificates src="system" />
    </trust-anchors>
  </base-config>
</network-security-config>
```

### 3.6 Manejo de errores, timeouts y reintentos

| Escenario | Comportamiento |
|-----------|----------------|
| OSRM tarda más de 10 s | `TimeoutException` → ruta en línea recta |
| OSRM responde 4xx/5xx | `_fallback(from, to)` |
| JSON inesperado | `catch` → `_fallback` |
| Firestore sin red | Caché local + cola de escrituras |
| Firestore sin permisos | El catálogo cae al embebido; las escrituras se ignoran y se reintentan |
| Firebase Auth falla | `AuthErrorMessage` traduce el código a español |
| GPS denegado | Se usa la ubicación por defecto de Mérida |

### 3.7 Parseo defensivo

El parseo de OSRM usa conversiones seguras (`as num?`, `as String?`,
`?? 0`) y comprueba listas nulas. No se confía en que el servidor devuelva
todos los campos. Lo mismo aplica a los `fromMap` de Firestore, que toleran
documentos incompletos o con tipos distintos (por ejemplo, enteros como
texto).

### 3.8 Protocolos utilizados

* **HTTPS/TLS** para todo el tráfico.
* **REST + JSON** para OSRM.
* **XYZ** (estándar de tiles) para OpenStreetMap.
* **gRPC / WebChannel** para Firestore (lo gestiona el SDK).
* **OAuth 2.0** para Google Sign-In.
* **Intents / URL schemes** para abrir Google Maps.

---

## 4. Theming, UI, DI, rutas, componentes, servicios y repositorios

### 4.1 Tema Material 3

`lib/theme/app_theme.dart` define un `ThemeData` con `useMaterial3: true` y
personaliza:

* `ColorScheme` (primario, secundario, superficie, error);
* tipografía con **Google Fonts** (Poppins para títulos, Inter para cuerpo);
* `AppBarTheme`, `CardThemeData`, `ChipThemeData`;
* `InputDecorationTheme` (campos rellenos, bordes redondeados, foco turquesa);
* `ElevatedButtonThemeData`, `OutlinedButtonThemeData`, `TextButtonThemeData`;
* `DialogThemeData`, `BottomSheetThemeData`, `DividerThemeData`,
  `SnackBarThemeData`.

### 4.2 Tokens de diseño

**Colores (`lib/theme/app_colors.dart`):**

| Token | Hex | Uso |
|-------|-----|-----|
| `primary` | `#123B50` | Azul petróleo, títulos y texto principal |
| `turquoise` | `#19B5A5` | Acciones, acentos y éxito |
| `mint` | `#D9F5ED` | Fondos suaves |
| `alert` | `#FF9F43` | Advertencias |
| `danger` | `#E74C3C` | Errores y cancelaciones |
| `darkGray` | `#25313B` | Texto de cuerpo |
| `muted` | `#6B7A86` | Texto secundario |
| `border` | `#E4E9EE` | Bordes y divisores |
| Fondo | `#F2F6F8` | Scaffold |

**Radios y sombras (`lib/theme/app_radii.dart`):**

| Token | Valor |
|-------|-------|
| `sm` / `md` / `lg` / `xl` / `pill` | 14 / 20 / 24 / 28 / 40 |
| `AppRadii.card` / `button` / `chip` / `input` / `sheet` | 24 / 20 / 40 / 20 / 28 |
| `AppShadows.soft` | Sombra azulada de 24 px de blur |
| `AppShadows.floating` | Sombra turquesa para elementos flotantes |

### 4.3 Widgets reutilizables (13)

| Widget | Archivo | Función |
|--------|---------|---------|
| `AppLogo` | `widgets/app_logo.dart` | Logo oficial (misma imagen que el icono) |
| `PrimaryButton` | `widgets/primary_button.dart` | Botón principal con estado de carga |
| `SoftCard` | `widgets/soft_card.dart` | Tarjeta con sombra suave |
| `RestaurantCard` | `widgets/restaurant_card.dart` | Tarjeta de restaurante + favorito |
| `WaitTimeBadge` | `widgets/wait_time_badge.dart` | Insignia de tiempo de espera |
| `QueueStatusChip` | `widgets/queue_status_chip.dart` | Estado de la fila (abierta/llena/cerrada) |
| `QueueProgressBar` | `widgets/queue_progress_bar.dart` | Progreso de la posición |
| `SearchField` | `widgets/search_field.dart` | Búsqueda con icono |
| `BottomNav` | `widgets/bottom_nav.dart` | Barra inferior de 4 pestañas |
| `PartySizeSelector` | `widgets/party_size_selector.dart` | Selector de personas |
| `NotificationCard` | `widgets/notification_card.dart` | Tarjeta de notificación |
| `PromotionCard` | `widgets/promotion_card.dart` | Tarjeta de promoción |
| `FilterSheet` | `widgets/filter_sheet.dart` | Panel de filtros (orden, zona, categoría) |

### 4.4 Pantallas (15)

| # | Pantalla | Ruta | Propósito |
|---|----------|------|-----------|
| 1 | `WelcomeScreen` | `/welcome` | Marca, eslogan y CTA |
| 2 | `LoginScreen` | `/login` | Login con correo o Google |
| 3 | `RegisterScreen` | `/register` | Registro con validación |
| 4 | `HomeScreen` | `/home` | Restaurantes cercanos, categorías y filtros |
| 5 | `ExploreScreen` | `/explore` | Mapa con todos los restaurantes |
| 6 | `MyTurnScreen` | `/my-turn` | Turno activo, posición y progreso |
| 7 | `ProfileScreen` | `/profile` | Perfil real, actividad y ajustes |
| 8 | `RestaurantDetailScreen` | `/restaurant/:id` | Detalle, promociones y favorito |
| 9 | `ConfirmTurnScreen` | `/confirm-turn/:id` | Personas y confirmación |
| 10 | `MapRouteScreen` | `/map` | Ruta a pie con pasos |
| 11 | `HistoryScreen` | `/history` | Historial de turnos |
| 12 | `NotificationsScreen` | `/notifications` | Notificaciones |
| 13 | `PromotionsScreen` | `/promotions` | Promociones |
| 14 | `EditProfileScreen` | `/profile/edit` | Edición del perfil en Firestore |
| 15 | `FavoritesScreen` | `/favorites` | Restaurantes favoritos |

> `MainShell` (`/home`, `/explore`, `/my-turn`, `/profile`) es el contenedor de
> las cuatro pestañas; no cuenta como pantalla de usuario.

### 4.5 Inyección de dependencias

Dos mecanismos complementarios:

1. **`get_it`** para la cadena `AuthRepository → AuthViewModel`, disponible
   para el router y para cualquier parte de la app.
2. **Constructor injection** en `TuTurnoApp` para el resto de repositorios y
   servicios. Esto hace explícitas las dependencias y permite inyectar fakes
   en pruebas.

```dart
runApp(
  TuTurnoApp(
    locationService: LocationService(),
    turnRepository: FirestoreTurnRepository(),
    queueRepository: FirestoreQueueRepository(),
    catalogRepository: FirestoreCatalogRepository(),
    favoritesRepository: FirestoreFavoritesRepository(),
  ),
);
```

### 4.6 Rutas y navegación

| Ruta | Tipo | Pantalla |
|------|------|----------|
| `/welcome` | pública | Bienvenida |
| `/login`, `/register` | públicas | Autenticación |
| `/home`, `/explore`, `/my-turn`, `/profile` | shell con estado | Pestañas |
| `/restaurant/:id` | push | Detalle |
| `/confirm-turn/:id` | push | Confirmar turno |
| `/map` | push (recibe `MapRouteArgs` por `extra`) | Ruta |
| `/history`, `/notifications`, `/promotions` | push | Listas |
| `/profile/edit`, `/favorites` | push | Perfil y favoritos |

* **Guard:** sin sesión, cualquier ruta protegida redirige a `/login`; con
  sesión, `/welcome`, `/login` y `/register` redirigen a `/home`.
* **Estado por pestaña:** `StatefulShellRoute.indexedStack` conserva el
  scroll y el estado de cada pestaña.
* **Errores:** `errorBuilder` muestra “Ruta no encontrada” y un botón para
  volver al inicio.

### 4.7 Servicios

| Servicio | Archivo | Responsabilidad |
|----------|---------|-----------------|
| `LocationService` | `services/location_service.dart` | Pedir permiso, obtener GPS y abrir ajustes |
| `RouteService` | `services/route_service.dart` | Consumir OSRM, parsear y hacer *fallback* |

Ambos son clases puras (sin estado global), se inyectan y se pueden sustituir
en pruebas.

### 4.8 Repositorios

| Repositorio | Contrato | Implementación real | Implementación de prueba |
|-------------|----------|---------------------|--------------------------|
| Autenticación | `AuthRepository` | `FirebaseAuthRepository` | `FakeAuthRepository` |
| Turnos | `TurnRepository` | `FirestoreTurnRepository` | `InMemoryTurnRepository` |
| Filas | `QueueRepository` | `FirestoreQueueRepository` | `null` (simulación) |
| Catálogo | `CatalogRepository` | `FirestoreCatalogRepository` | `null` (embebido) |
| Favoritos | `FavoritesRepository` | `FirestoreFavoritesRepository` | `InMemoryFavoritesRepository` |

### 4.9 Convenciones de UI

* Componentes pequeños y con una sola responsabilidad.
* `SafeArea` + `SingleChildScrollView` en formularios para teclados pequeños.
* Estados vacíos explícitos (por ejemplo, favoritos sin elementos).
* `SnackBar` para errores y confirmaciones.
* Botones con estado `loading` para evitar dobles envíos.
* Imágenes remotas con `errorBuilder` para no romper la UI sin red.
* Textos en español, tono cercano y consistente.

### 4.10 Accesibilidad y responsive

* Contraste alto entre texto (`#25313B`) y fondo (`#F2F6F8`).
* Áreas táctiles de al menos 48 dp en botones y tarjetas.
* `MediaQuery` y `LayoutBuilder` en el mapa y en listas.
* `textScaleFactor` respetado por los widgets estándar de Flutter.
* `Semantics` implícito en botones e iconos con `tooltip` cuando aplica.

### 4.11 Identidad visual y logo

* Imagen maestra: `img/Minimalist_app_logo_Tu_Turno_6a4845dd_2K.jpg`
  (2048×2048).
* Asset de la app: `assets/img/logo.png` (512×512).
* Icono de escritorio: `ic_launcher.png` en `mipmap-mdpi` a `mipmap-xxxhdpi`
  y los 15 tamaños de `AppIcon.appiconset` en iOS.
* Script reproducible: `tools/gen_icons.ps1`.
* El widget `AppLogo` usa la misma imagen en Bienvenida, Login y Registro.

---

## 5. Código seguro, Firebase Login y OWASP Mobile Top 10

### 5.1 Autenticación real con Firebase

`FirebaseAuthRepository` implementa:

| Operación | Método |
|-----------|--------|
| Login con correo | `signInWithEmailAndPassword` |
| Registro | `createUserWithEmailAndPassword` + `updateDisplayName` |
| Login con Google | `GoogleSignIn` + `GoogleAuthProvider.credential` |
| Recuperar contraseña | `sendPasswordResetEmail` |
| Cerrar sesión | `GoogleSignIn.signOut` + `FirebaseAuth.signOut` |
| Sesión persistida | `authStateChanges()` |
| Perfil en tiempo real | `watchProfile(uid)` sobre `users/{uid}` |

El proveedor **Correo/Contraseña está habilitado** en el proyecto
`tuturno-f6ea9` (verificado contra Identity Toolkit: un intento con
credenciales inexistentes devuelve `INVALID_LOGIN_CREDENTIALS`, no
`OPERATION_NOT_ALLOWED`).

### 5.2 Validación de entradas

`lib/core/utils/validators.dart`:

| Campo | Regla |
|-------|-------|
| Correo | Regex estricta `usuario@dominio.tld` |
| Contraseña | Mínimo 8 caracteres, al menos una letra y un número |
| Confirmación | Debe coincidir con la contraseña |
| Nombre completo | Mínimo 3 caracteres y al menos nombre + apellido |
| Teléfono | Opcional; 10 a 15 dígitos |
| Foto | Opcional; URL absoluta `http(s)` |

Los formularios usan `Form` + `TextFormField` con
`autovalidateMode: AutovalidateMode.onUserInteraction`.

### 5.3 Manejo de errores sin filtrar detalles

`lib/core/errors/auth_error_message.dart` traduce los códigos de Firebase
(`invalid-credential`, `email-already-in-use`, `weak-password`,
`user-not-found`, `network-request-failed`, etc.) a mensajes en español. Si
el código no se reconoce, se devuelve un mensaje genérico; nunca se muestra
la excepción cruda ni la traza al usuario.

### 5.4 Reglas de Firestore (mínimo privilegio)

```javascript
match /users/{userId} {
  allow read, write: if request.auth != null
                     && request.auth.uid == userId
                     && request.resource.data.uid == userId;

  match /turns/{turnId}        { allow read, write: if request.auth.uid == userId; }
  match /history/{turnId}      { allow read, write: if request.auth.uid == userId; }
  match /notifications/{id}    { allow read, write: if request.auth.uid == userId; }
  match /favorites/{id}        { allow read, write: if request.auth.uid == userId; }
}

match /queues/{restaurantId} {
  allow read: if request.auth != null;
  allow create, update: if request.auth != null;
  allow delete: if false;
}

match /restaurants/{id} { allow read: if request.auth != null; allow write: if false; }
match /promotions/{id}  { allow read: if request.auth != null; allow write: if false; }

match /{document=**} { allow read, write: if false; } // denegado por defecto
```

Consecuencias:

* un usuario **no puede leer ni escribir** el perfil de otro;
* el catálogo **no se puede modificar** desde la app;
* las filas se pueden actualizar, pero **no borrar**;
* cualquier colección nueva queda denegada hasta que se añada una regla.

### 5.5 Seguridad en el transporte

* Todo el tráfico es HTTPS.
* `usesCleartextTraffic="false"` y `network_security_config.xml` con
  `cleartextTrafficPermitted="false"`.
* Solo se confía en los certificados del sistema.
* Firebase y OSRM ya sirven TLS; no hay endpoints HTTP.

### 5.6 Seguridad del almacenamiento local

* No se guardan contraseñas, tokens ni claves en `SharedPreferences`.
* La sesión la gestiona el SDK de Firebase Auth (almacenamiento seguro de la
  plataforma).
* `android:allowBackup="false"` y `android:fullBackupContent="false"` evitan
  copias de seguridad de los datos de la app.
* `flutter_secure_storage` y `shared_preferences` **no se usan** (se
  retiraron para reducir superficie y dependencias muertas).
* Los datos de Firestore se cifran en tránsito y en reposo; el acceso se
  limita con reglas.

### 5.7 Endurecimiento del release

| Medida | Implementación |
|--------|----------------|
| Firma con keystore propio | `android/app/upload-keystore.jks` + `android/key.properties` (ignorado por git) |
| Sin llaves de debug en release | `signingConfig` condicional; si falta el keystore, usa debug solo para pruebas locales |
| Minificación y reducción | `isMinifyEnabled = true`, `isShrinkResources = true` |
| Reglas R8/ProGuard | `android/app/proguard-rules.pro` |
| Banner de debug oculto | `debugShowCheckedModeBanner: false` |
| Activity exportada solo la principal | `android:exported="true"` únicamente en `MainActivity` |
| Sin logs verbosos | `-assumenosideeffects` para `Log.v` y `Log.d` |
| Lints | `flutter_lints` + `flutter analyze` limpio |

### 5.8 Mapeo OWASP Mobile Top 10 (2024)

| Riesgo | Medida en Tu Turno | Estado |
|--------|--------------------|--------|
| **M1** Uso incorrecto de la plataforma | Permisos mínimos, runtime permissions, validación de entradas | ✅ |
| **M2** Almacenamiento inseguro | Sin secretos locales, `allowBackup=false`, reglas de Firestore | ✅ |
| **M3** Comunicaciones inseguras | HTTPS estricto, cleartext bloqueado, anclas del sistema | ✅ (sin pinning) |
| **M4** Autenticación insuficiente | Firebase Auth, política de contraseña, recuperación, logout | ✅ (sin MFA) |
| **M5** Criptografía insuficiente | TLS + hashing gestionado por Firebase, sin criptografía casera | ✅ |
| **M6** Código inseguro | Sin `print`, parseo defensivo, errores traducidos, firma de release | ✅ |
| **M7** Mala configuración | Sin banner debug, paquete restringido, release firmado, network config | ✅ |
| **M8** Suplantación de código | `exported` explícito, firma verificada; falta Play Integrity | ⚠️ parcial |
| **M9** Ingeniería inversa | R8 + shrink; ofuscación Dart opcional no aplicada en este APK | ⚠️ parcial |
| **M10** Funcionalidad extra / debug | Sin flags ni endpoints de debug; análisis limpio | ✅ |

> El detalle completo, con evidencia archivo por archivo, está en
> [`docs/SEGURIDAD_OWASP.md`](SEGURIDAD_OWASP.md).

### 5.9 Riesgos residuales y hoja de ruta

1. **Google Sign-In en release:** hay que registrar la huella **SHA-1** del
   keystore de release en Firebase Console y volver a descargar
   `google-services.json`. El login por correo no depende de esto.
2. **MFA:** Firebase lo ofrece con Identity Platform (plan de pago).
3. **Certificate pinning:** solo tendría sentido con una API propia; hoy se
   usan servicios de terceros con TLS.
4. **Integridad de la app:** Play Integrity API para detectar re-firmado.
5. **Ofuscación Dart:** compilar con `--obfuscate --split-debug-info` y
   conservar los símbolos para leer *stack traces*.
6. **App Check:** atestación de dispositivo para Firestore.

---

## 6. Testing: unitarias, widgets e integración

### 6.1 Estrategia

```text
                 ▲  Integración (flujo completo en dispositivo)
                ╱ ╲
               ╱   ╲   Widget (router + providers + pantallas)
              ╱─────╲
             ╱       ╲  Unitarias (modelos, validadores, repos, ViewModels)
            ╱─────────╲
```

* **Unitarias:** lógica pura, sin Flutter ni Firebase.
* **Widget:** montan widgets reales con repositorios falsos.
* **Integración:** flujo completo (bienvenida → registro → inicio) con la app
  real y un `AuthRepository` en memoria.

### 6.2 Herramientas

| Herramienta | Uso |
|-------------|-----|
| `flutter_test` | `test`, `testWidgets`, `expect`, `pump` |
| `integration_test` (SDK) | Prueba de integración en dispositivo/emulador |
| `FakeAuthRepository` | Autenticación en memoria para tests |
| `InMemoryTurnRepository` | Turnos, historial y notificaciones en memoria |
| `InMemoryFavoritesRepository` | Favoritos en memoria |

Ninguna prueba toca Firebase, GPS ni la red.

### 6.3 Inventario de pruebas (67)

| Archivo | Tipo | Qué cubre | Pruebas |
|---------|------|-----------|---------|
| `test/core/validators_test.dart` | Unitaria | Correo, contraseña, confirmación, nombre | 7 |
| `test/models/app_user_test.dart` | Unitaria | Serialización, `firstName`, `initials`, errores de Auth | 7 |
| `test/models/serialization_test.dart` | Unitaria | `Turn`, `AppNotification`, `Restaurant`, `Promotion`, `QueueState` | 11 |
| `test/data/turn_repository_test.dart` | Unitaria | `InMemoryTurnRepository` (streams, historial, notificaciones) | 4 |
| `test/state/auth_viewmodel_test.dart` | Unitaria | Login, registro, Google, logout, reset, perfil | 13 |
| `test/state/app_state_repository_test.dart` | Unitaria | `bindUser`, `joinQueue`, cancelar, notificaciones | 6 |
| `test/state/favorites_and_filters_test.dart` | Unitaria | Favoritos y filtros (categoría, zona, orden, limpiar) | 11 |
| `test/core/app_router_test.dart` | Widget | Guard de sesión y navegación declarativa | 7 |
| `test/widget_test.dart` | Widget | La bienvenida muestra la marca | 1 |
| `integration_test/app_flow_test.dart` | Integración | Bienvenida → registro → inicio | 1 |

**Total:** 67 pruebas en `test/` (10 archivos, 19 grupos) + 1 prueba de
integración.

### 6.4 Pruebas unitarias destacadas

* **Serialización tolerante:** un `Turn` con enteros enviados como texto, un
  `QueueState` sin `updatedAt` o una notificación con tipo desconocido no
  rompen la app.
* **Reglas de negocio:** `QueueState.waitFor(4) == 16`,
  `statusFor(41) == busy`.
* **ViewModels:** estados `loading/success/failure`, mensajes en español,
  actualización optimista del perfil y reversión si el repositorio falla.
* **Filtros:** la categoría recorta la lista, la zona usa palabras clave
  (Centro incluye Santa Lucía, Santa Ana, Plaza Grande y Calle 47), el orden
  por espera y por rating funciona, y `clearFilters` restablece todo.

### 6.5 Pruebas de widgets

`test/core/app_router_test.dart` monta un `MaterialApp.router` real con
`AppState` y `AuthViewModel` falsos y verifica:

1. sin sesión, `/home` redirige a `/login`;
2. con sesión, `/welcome` redirige a `/home`;
3. con sesión, `/login` y `/register` se abandonan;
4. al cerrar sesión desde `/home` se vuelve a `/login`;
5. `/welcome` navega a `/register` y `/login` con `push`;
6. `push` + `pop` sobre una pestaña conserva la pestaña;
7. una ruta inexistente muestra el `errorBuilder`.

`test/widget_test.dart` verifica que la bienvenida muestra “Tu Turno” y
“Comenzar” con `FakeAuthRepository`.

### 6.6 Prueba de integración

`integration_test/app_flow_test.dart` usa
`IntegrationTestWidgetsFlutterBinding` y monta `TuTurnoApp` completo:

```dart
await tester.pumpWidget(TuTurnoApp(authRepository: FakeAuthRepository()));
await tester.pump(const Duration(milliseconds: 300));
expect(find.text('Tu Turno'), findsOneWidget);

await tester.tap(find.text('Comenzar'));
await tester.pumpAndSettle();
expect(find.text('Crea tu cuenta'), findsOneWidget);

// Rellena el formulario y crea la cuenta…
await tester.tap(find.text('Crear cuenta'));
await tester.pumpAndSettle();
expect(find.byType(HomeScreen), findsOneWidget);
```

> **Nota honesta:** esta prueba requiere un dispositivo o emulador Android
> conectado. En el entorno de compilación usado para este documento no había
> emulador disponible, por lo que la prueba **compila y está lista**, pero no
> se ejecutó aquí. El comando es:
> `flutter test integration_test/app_flow_test.dart`.

### 6.7 Cómo ejecutar

```bash
flutter pub get
flutter analyze --no-pub      # 0 issues
flutter test                  # 67/67
flutter test --coverage       # genera coverage/lcov.info
flutter test integration_test/app_flow_test.dart   # requiere dispositivo
```

Resultado actual:

```text
Analyzing misty-mountain...
No issues found! (ran in 10.8s)

00:05 +67: All tests passed!
```

### 6.8 Integración continua

`.github/workflows/ci.yml` se ejecuta en cada `push` a `main`, en tags `v*` y
en pull requests:

1. `flutter pub get`;
2. `flutter analyze --no-pub`;
3. `flutter test --coverage`;
4. resumen de cobertura;
5. build de Android release (solo en `push`).

### 6.9 Plan de pruebas manuales en dispositivo

| # | Caso | Resultado esperado |
|---|------|--------------------|
| 1 | Registro con correo nuevo | Crea usuario, perfil en Firestore y entra a Inicio |
| 2 | Login con contraseña incorrecta | Mensaje en español, sin traza técnica |
| 3 | Login con Google | Sesión iniciada y perfil creado |
| 4 | Editar perfil (nombre, teléfono, foto) | Se guarda y se refleja al instante |
| 5 | Agregar/quitar favorito | Corazón cambia y persiste tras reiniciar |
| 6 | Unirse a una fila | Posición y espera reales; notificación creada |
| 7 | Cancelar turno | Pasa al historial y libera la fila |
| 8 | Filtros (orden, zona, categoría) | La lista cambia; “Limpiar” restablece |
| 9 | Permiso de ubicación concedido | Orden por distancia y mapa centrado en el usuario |
| 10 | Permiso denegado | La app sigue con la ubicación de Mérida |
| 11 | Modo avión + abrir la app | Catálogo embebido y datos cacheados |
| 12 | Modo avión + unirse a fila | Se encola y sincroniza al volver la red |
| 13 | Cerrar sesión | Vuelve a login y limpia datos de usuario |
| 14 | Instalar el APK firmado | Instala sin errores y abre con el logo correcto |

### 6.10 Cobertura y siguientes pasos

* La cobertura se genera con `flutter test --coverage` y se resume en CI.
* Próximos pasos: añadir pruebas de integración para el flujo de fila y
  favoritos, y ejecutar `integration_test` en un emulador Android dentro de
  CI (por ejemplo, con `reactivecircus/android-emulator-runner`).

---

## 7. Permisos

### 7.1 Android (`AndroidManifest.xml`)

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-feature android:name="android.hardware.location.gps" android:required="false"/>
```

* Solo se declaran los permisos necesarios.
* `ACCESS_FINE_LOCATION` se usa para ordenar por distancia y para el origen
  de la ruta; `ACCESS_COARSE_LOCATION` es el respaldo.
* El GPS no es obligatorio (`required="false"`): la app funciona sin él.

### 7.2 iOS (`Info.plist`)

| Clave | Texto |
|-------|-------|
| `NSLocationWhenInUseUsageDescription` | “Tu Turno usa tu ubicación para mostrarte los restaurantes más cercanos, el tiempo de espera real de cada fila y la ruta a pie hasta tu turno.” |
| `NSLocationAlwaysUsageDescription` | “Se usa únicamente mientras la app está en uso para mantenerte al tanto de la posición de tu turno.” |
| `NSPhotoLibraryUsageDescription` | Descripción para seleccionar la foto de perfil. |

### 7.3 Flujo en tiempo de ejecución

`LocationService.locate()`:

1. Comprueba si el servicio de ubicación está encendido
   (`Geolocator.isLocationServiceEnabled()`).
2. Pide `Permission.locationWhenInUse` con `permission_handler`.
3. Si se concede, obtiene la posición con `Geolocator.getCurrentPosition`
   (precisión alta, límite de 10 s).
4. Si falla, usa `getLastKnownPosition()` y marca `isPrecise = false`.
5. Si no hay permiso o GPS, devuelve `null` y la app usa la ubicación de
   Mérida (`20.9671, -89.6237`).

El permiso se pide **después del primer frame** (`addPostFrameCallback`), no
dentro de `build`, para no bloquear el arranque.

### 7.4 Estados y degradación

| Estado | UI |
|--------|----|
| `granted` | “Ubicación activa” + coordenadas |
| `denied` | “Permiso denegado” + botón para reintentar |
| `permanentlyDenied` | “Permiso bloqueado” + botón para abrir ajustes |
| `serviceDisabled` | “GPS apagado” + instrucciones |
| `unavailable` | “No disponible” (emulador/web) |

La pantalla de Perfil muestra el estado real y permite reintentar o abrir los
ajustes del sistema (`openAppSettings`).

### 7.5 Buenas prácticas aplicadas

* Pedir el permiso **en contexto** (al usar la función), no al instalar.
* Explicar para qué se usa antes de pedirlo.
* Degradar sin romper la app si se deniega.
* No pedir ubicación en segundo plano.
* No pedir permisos que no se usan.

---

## 8. Estrategia de versiones

### 8.1 SemVer

`pubspec.yaml`:

```yaml
version: 1.2.0+2
```

| Componente | Significado | Cuándo cambia |
|------------|-------------|---------------|
| `MAJOR` (1) | Cambios incompatibles | Esquema de datos o flujo de navegación incompatible |
| `MINOR` (2) | Funcionalidad nueva compatible | Nuevas pantallas, Firestore, filtros |
| `PATCH` (0) | Correcciones | Bugs, mejoras internas |
| `+2` | Build number | **Cada** compilación publicada |

En Android, `1.2.0` es `versionName` y `2` es `versionCode`; en iOS,
`CFBundleShortVersionString` y `CFBundleVersion`.

### 8.2 Reglas de incremento

* **Nunca** se reutiliza un `versionCode` en una compilación publicada.
* Un cambio de esquema Firestore que rompa compatibilidad → `MAJOR`.
* Una funcionalidad nueva → `MINOR` y `build +1`.
* Un hotfix → `PATCH` y `build +1`.
* El `CHANGELOG.md` se actualiza **antes** de etiquetar.

### 8.3 Historial (`CHANGELOG.md`)

Sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/):

| Versión | Fecha | Resumen |
|---------|-------|---------|
| `1.2.0` | 2026-12-01 | Firestore, perfil real, favoritos, filtros, logo |
| `1.1.0` | 2026-11-30 | Firebase Auth, MVVM, validación, offline |
| `1.0.0` | 2026-11-02 | Prototipo inicial con mapa y 60 restaurantes |

### 8.4 Git, tags y CI

* Ramas: `main` (estable) y ramas de trabajo por funcionalidad.
* Tags de release: `v1.2.0` (coinciden con `pubspec.yaml`).
* CI en `push` a `main`, tags `v*` y pull requests.
* El build de release se genera desde el tag para que el APK corresponda
  exactamente al código publicado.

```bash
git tag -a v1.2.0 -m "Tu Turno 1.2.0"
git push origin v1.2.0
```

### 8.5 Compatibilidad

| Plataforma | Versión mínima | Notas |
|------------|----------------|-------|
| Android | API 24 (Android 7.0) | `minSdk = flutter.minSdkVersion` (24) |
| Android objetivo | API 36 | `targetSdk = 36`, `compileSdk = 36` |
| iOS | La que exige Flutter 3.35 | Proyecto iOS incluido; no compilado en Windows |
| Dart | `^3.9.2` | `environment.sdk` |

### 8.6 Checklist de versión

1. Actualizar `version` en `pubspec.yaml`.
2. Actualizar `CHANGELOG.md`.
3. `flutter analyze` y `flutter test` en verde.
4. Compilar release y verificar la firma.
5. Probar el APK en un dispositivo limpio.
6. Etiquetar (`vX.Y.Z`) y publicar.
7. Adjuntar el APK y el checksum.

---

## 9. Liberaciones: APK firmado y App Bundle

### 9.1 Artefactos

| Artefacto | Ruta | Tamaño | Estado |
|-----------|------|--------|--------|
| APK de release | `releases/TuTurno-v1.2.0.apk` | 53.8 MB | Firmado y verificado |
| APK de build | `build/app/outputs/flutter-apk/app-release.apk` | 53.8 MB | Generado por Gradle |
| App Bundle (opcional) | `build/app/outputs/bundle/release/app-release.aab` | — | Se genera con `flutter build appbundle` |

**SHA-256 del APK publicado:**

```text
2F7AC14C25F3B8BB93C7F3B8B4D75DD181A3E54DF12091FFEEB4CCB9EC697CD4
```

### 9.2 Keystore

| Dato | Valor |
|------|-------|
| Archivo | `android/app/upload-keystore.jks` |
| Alias | `upload` |
| DN del certificado | `CN=Equipo 3 - Proyecto UTM, OU=Desarrollador: Equipo 3, OU=Grupo 10C IDGS, O=Universidad Tecnologica Metropolitana, L=Merida, ST=Yucatan, C=MX` |
| Credenciales | `android/key.properties` (**ignorado por git**) |
| Validez | 2026-11-30 → 2054-04-17 |
| SHA-256 del certificado | `DC:2C:C7:DA:FB:F2:95:0E:D5:97:A3:65:BD:60:D7:37:F9:8A:5A:AA:87:E6:AA:51:2B:47:4B:22:92:6B:B4:D3` |
| Respaldo | Copia segura fuera del repositorio (el `.jks` también está ignorado) |

`android/app/build.gradle.kts` lee `key.properties` y crea la
`signingConfig` de release. Si el archivo no existe (por ejemplo, en un
clon nuevo), el build usa la firma de debug solo para pruebas locales; el
release oficial siempre se firma con el keystore.

### 9.3 Compilar y firmar

```bash
flutter clean
flutter pub get
flutter build apk --release
```

Salida esperada:

```text
Running Gradle task 'assembleRelease'...
√ Built build\app\outputs\flutter-apk\app-release.apk (53.8MB)
```

### 9.4 Verificar la firma

```powershell
$buildTools = Get-ChildItem "$env:LOCALAPPDATA\Android\Sdk\build-tools" -Directory |
  Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1

cmd /c "`"$($buildTools.FullName)\apksigner.bat`" verify --print-certs `"build\app\outputs\flutter-apk\app-release.apk`""
```

Resultado:

```text
V2 Signer: certificate DN: CN=Equipo 3 - Proyecto UTM, OU=Desarrollador: Equipo 3,
OU=Grupo 10C IDGS, O=Universidad Tecnologica Metropolitana, L=Merida,
ST=Yucatan, C=MX
```

Huella SHA-256 del certificado:

```text
DC:2C:C7:DA:FB:F2:95:0E:D5:97:A3:65:BD:60:D7:37:
F9:8A:5A:AA:87:E6:AA:51:2B:47:4B:22:92:6B:B4:D3
```

También se puede comprobar el hash del APK:

```powershell
Get-FileHash build\app\outputs\flutter-apk\app-release.apk -Algorithm SHA256
```

### 9.5 Instalación

```bash
adb install -r releases/TuTurno-v1.2.0.apk
```

Requisitos:

* Android 7.0 (API 24) o superior.
* Conexión a internet para el primer login y la sincronización.
* La app funciona sin conexión con el catálogo embebido y la caché local.

### 9.6 App Bundle (para Google Play)

```bash
flutter build appbundle --release
```

Genera `build/app/outputs/bundle/release/app-release.aab`. Para subirlo a Play
Console hay que:

1. Usar el mismo keystore (o Play App Signing).
2. Registrar la huella SHA-1/SHA-256 en Firebase para Google Sign-In.
3. Completar la ficha de la tienda (icono 512×512, capturas, política de
   privacidad).
4. Subir al canal interno y probar.

### 9.7 Distribución directa del APK

* El APK se publica en `releases/TuTurno-v1.2.0.apk` dentro del repositorio
  (53.8 MB, por debajo del límite de 100 MB de GitHub).
* Se recomienda acompañarlo de un archivo `SHA256SUMS.txt` para que el usuario
  verifique la integridad.
* Para instalarlo, el usuario debe permitir “Instalar apps desconocidas” para
  el navegador o el gestor de archivos.
* Al estar firmado con el keystore del equipo, las actualizaciones futuras
  deben usar el mismo keystore; de lo contrario, Android rechaza la
  actualización.

### 9.8 Rollback

* Conservar los APK de versiones anteriores en `releases/`.
* Si una versión falla, publicar un `PATCH` con el fix; no se puede bajar el
  `versionCode` en Play Store.
* Para distribución directa, el usuario puede instalar la versión anterior
  solo si tiene un `versionCode` mayor o igual; por eso se recomienda
  conservar los artefactos.

### 9.9 Checklist de liberación

- [x] `flutter analyze` sin incidencias.
- [x] `flutter test` 67/67.
- [x] `version` y `CHANGELOG` actualizados.
- [x] Keystore de release configurado.
- [x] APK compilado y firmado.
- [x] Firma verificada con `apksigner`.
- [x] APK copiado a `releases/`.
- [x] Reglas de Firestore desplegadas.
- [x] Catálogo sembrado en Firestore.
- [ ] SHA-1 de release registrado en Firebase (Google Sign-In).
- [ ] Prueba de integración ejecutada en emulador.
- [ ] Ofuscación Dart (`--obfuscate --split-debug-info`).

---

## 10. Anexos

### A. Comandos útiles

```bash
# Dependencias y análisis
flutter pub get
flutter analyze --no-pub

# Pruebas
flutter test
flutter test --coverage
flutter test integration_test/app_flow_test.dart

# Build
flutter build apk --release
flutter build appbundle --release

# Firma
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk

# Firestore
firebase deploy --only firestore:rules --project tuturno-f6ea9
dart run tool/seed_catalog.dart

# Iconos
powershell -ExecutionPolicy Bypass -File tools\gen_icons.ps1
```

### B. Archivos y secretos

| Archivo | ¿Se versiona? | Contenido |
|---------|---------------|-----------|
| `android/key.properties` | ❌ No | Contraseñas del keystore |
| `android/app/upload-keystore.jks` | ❌ No | Keystore de release (secreto; respaldar fuera del repo) |
| `google-services.json` | ✅ Sí | Configuración pública de Firebase |
| `lib/firebase_options.dart` | ✅ Sí | API keys públicas de Firebase |
| `.env` | ❌ No | No se usa; no hay secretos de servidor |

> Las API keys de Firebase no son secretas: la seguridad depende de las reglas
> de Firestore y de las restricciones de la clave en Google Cloud. Aun así, se
> recomienda restringir la clave por paquete y huella SHA-1 en producción.

### C. Glosario

| Término | Definición |
|---------|------------|
| **MVVM** | Model-View-ViewModel: separa datos, vista y estado de presentación |
| **DI** | Dependency Injection: proporcionar dependencias desde fuera |
| **Offline-first** | La app funciona sin red y sincroniza al recuperarla |
| **Snapshot** | Emisión en tiempo real de un documento/consulta de Firestore |
| **Transacción** | Operación atómica de lectura + escritura en Firestore |
| **SemVer** | Versionado `MAJOR.MINOR.PATCH` |
| **R8** | Minificador/ofuscador de código Android |
| **Keystore** | Almacén de claves usado para firmar el APK |
| **OSRM** | Motor de ruteo open source usado para la ruta a pie |

### D. Referencias

* Flutter: <https://docs.flutter.dev>
* provider: <https://pub.dev/packages/provider>
* go_router: <https://pub.dev/packages/go_router>
* get_it: <https://pub.dev/packages/get_it>
* Cloud Firestore: <https://firebase.google.com/docs/firestore>
* Firebase Auth: <https://firebase.google.com/docs/auth>
* OSRM API: <https://project-osrm.org/docs/v5.24.0/api/>
* OpenStreetMap tiles: <https://operations.osmfoundation.org/policies/tiles/>
* OWASP Mobile Top 10: <https://owasp.org/www-project-mobile-top-10/>
* Keep a Changelog: <https://keepachangelog.com/es-ES/1.1.0/>
* SemVer: <https://semver.org/lang/es/>

---

**Equipo 3 — Universidad Tecnológica Metropolitana — 10C IDGS**  
*Tu tiempo vale más que esperar.*
