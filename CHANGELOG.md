# Changelog

Todo notable de este proyecto se documenta aquí.
El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y
la versión adota [SemVer](https://semver.org/lang/es/):

* **MAJOR** — cambios incompatibles (esquema de datos o flujo de navegación).
* **MINOR** — funcionalidad nueva y compatible.
* **PATCH** — correcciones y mejoras internas sin cambio de funcionalidad.

El número tras el `+` (`build number`) se incrementa en **cada** compilación
publicada y corresponde al `versionCode` de Android / `CFBundleVersion` de iOS.

---

## [1.2.0] — 2026-12-01

### Added
- **Datos reales en Firestore** (se sustituyen los datos estáticos):
  - `users/{uid}/turns/current` — turno activo.
  - `users/{uid}/history/{id}` — historial de visitas.
  - `users/{uid}/notifications/{id}` — notificaciones.
  - `queues/{restaurantId}` — **fila compartida** entre usuarios: al unirse o
    cancelar se actualiza el documento (transacción) y todos ven el mismo
    tiempo de espera.
  - `restaurants/{id}` y `promotions/{id}` — catálogo editable desde la
    consola de Firebase, con **respaldo al catálogo embebido** si está vacío o
    no hay red (offline-first).
- Repositorios abstractos con inyección de dependencias: `TurnRepository`,
  `QueueRepository`, `CatalogRepository` (implementaciones `Firestore*` en
  producción e `InMemoryTurnRepository` en pruebas/modo invitado).
- Serialización `toMap`/`fromMap` de `Turn`, `AppNotification`, `Restaurant`,
  `Promotion` y `QueueState` (fechas ISO-8601, tolerancia al formato REST).
- Script de siembra del catálogo: `dart run tool/seed_catalog.dart`.
- 21 pruebas nuevas (serialización, repositorios y `AppState` con
  repositorios): **53 tests** en total.

- **Perfil completo desde la base de datos**:
  - pantalla **Editar perfil** (`/profile/edit`): nombre, teléfono, colonia y
    foto, guardados en `users/{uid}` y sincronizados en tiempo real (también
    en Firebase Auth).
  - `AuthViewModel.profile` escucha `users/{uid}` con `watchProfile`.
  - **Restaurantes favoritos** (`users/{uid}/favorites/{id}`) con botón de
    corazón en cada tarjeta y pantalla de favoritos (`/favorites`).
  - Secciones Privacidad, Ayuda y soporte, Términos y condiciones y estado
    real de permisos de ubicación con acceso a ajustes del sistema.
- **Filtros funcionales**: panel de filtros con orden (cercanía, espera,
  valoración), zona y categoría; las categorías se derivan del catálogo real
  y "Limpiar" restablece todo.
- **Identidad visual**: logo oficial como icono de lanzamiento (Android e
  iOS) y como marca en bienvenida, login y registro (`tools/gen_icons.ps1`).
- 14 pruebas nuevas (perfil, favoritos y filtros): **67 tests** en total.

### Changed
- `AppState` recibe los repositorios por constructor y se vincula a la sesión
  con `bindUser(uid)` desde `_SessionBinder`.
- Las escrituras son *fire-and-forget*: Firestore las encola sin red y los
  `snapshots()` las reflejan al reconectar.
- `firestore.rules`: reglas de `queues`, `restaurants` y `promotions`
  (lectura autenticada; catálogo de solo escritura para la app).
- Versión de app: `1.2.0+2` (`versionCode` 2).

### Documentation
- `docs/RUBRICA_9_PUNTOS.md`: arquitectura, datos/offline, APIs, UI/DI/rutas,
  seguridad/OWASP, testing, permisos, versiones y liberaciones.
- `docs/SEGURIDAD_OWASP.md` actualizado al estado real (permisos en runtime,
  keystore, R8, `allowBackup=false`).
- APK firmado de distribución en `releases/TuTurno-v1.2.0.apk`.
- Prueba de integración en `integration_test/app_flow_test.dart`.
- Dependencias sin uso retiradas (`shared_preferences`,
  `flutter_secure_storage`).

## [1.1.0] — 2026-11-30

### Added
- **Firebase Authentication** con correo/contraseña y Google (`AuthRepository`
  + `FirebaseAuthRepository`).
- Perfil de usuario persistido en **Cloud Firestore** (`users/{uid}`).
- **Persistencia offline** de Firestore habilitada (caché local + escrituras
  encoladas sin red).
- Capa **MVVM**: `AuthViewModel` con `AuthRepository` abstracto e inyección de
  dependencias en `TuTurnoApp`.
- Validación de formulario (`Form`/`TextFormField`) con reglas de correo,
  contraseña (8+ caracteres, letras y números), confirmación y nombre completo.
- Mensajes de error de autenticación traducidos al español desde los códigos
  de Firebase/Google (`AuthErrorMessage`).
- Pruebas unitarias de validadores, serialización de `AppUser`, mapeo de
  errores y `AuthViewModel` (25 tests en total).
- `CHANGELOG.md` con estrategia SemVer.

### Changed
- `AppState.signIn` (demo) reemplazado por `AppState.applyAuthUser`, sincronizado
  desde la sesión real de Firebase mediante `_SessionBinder`.
- Login y registro ahora consumen `AuthViewModel` en lugar de lógica local.

## [1.0.0] — 2026-11-02

### Added
- Versión inicial del prototipo **Tu Turno**: filas virtuales para restaurantes
  de Mérida.
- 13 pantallas, 11 widgets reutilizables, tema Material 3 con tokens de color.
- Mapa con `flutter_map` (OpenStreetMap), rutas a pie con OSRM y 60
  restaurantes en catálogo local.
- Estado global con `provider` y simulación en vivo de tiempos de fila.
- Corrección del build de Android (SDK 36, JDK y override de `path_provider`).

[1.1.0]: https://github.com/WolfSlayer04/tuTurno/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/WolfSlayer04/tuTurno/releases/tag/v1.0.0
