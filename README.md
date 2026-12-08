# Tu Turno

Aplicación móvil Flutter de **filas virtuales** para restaurantes en **Mérida, Yucatán**.

> **Eslogan:** Tu tiempo vale más que esperar.

Tu Turno no es una app de reservaciones tradicionales: el usuario se incorpora a una fila existente, consulta su posición y tiempo estimado, y aprovecha el tiempo mientras llega su turno.

---

## Características

- Bienvenida, **login y registro reales con Firebase Auth** (correo/contraseña y Google)
- Inicio con restaurantes cercanos, **categorías reales del catálogo** y
  **panel de filtros** (orden por distancia/espera/valoración, zona y
  categoría)
- **Explorar con mapa** (OpenStreetMap) + 60 restaurantes reales de Mérida
- Detalle de restaurante, promociones y unirse a la fila
- **Favoritos** con corazón en cada tarjeta, guardados en Firestore y
  sincronizados entre dispositivos
- Confirmación de turno con selector de personas
- **Mi turno** con posición, estimado dinámico y progreso de fila
- Mapa de ruta a pie (OSRM) con pasos y apertura en Google Maps
- Notificaciones, promociones, **perfil editable** (nombre, teléfono,
  colonia, foto) e historial de turnos
- **Datos reales en Firestore** con respaldo offline del catálogo
- **Logo propio** como icono de lanzamiento en Android e iOS

---

## Requisitos

- [Flutter](https://docs.flutter.dev/get-started/install) 3.35+ (Dart 3.9+)
- Android Studio / VS Code / Cursor
- Emulador Android, dispositivo físico, Chrome o Windows

```bash
flutter doctor
```

---

## Cómo ejecutar

```bash
git clone https://github.com/WolfSlayer04/tuTurno.git
cd tuTurno
flutter pub get
flutter run
```

Dispositivos útiles:

```bash
flutter run -d chrome      # Web
flutter run -d windows     # Desktop
flutter run                # Emulador / teléfono conectado
```

### Autenticación (Firebase)

* **Correo y contraseña**: registro con nombre, correo y contraseña (8+ caracteres
  con letras y números) e inicio de sesión, ambos validados con `Form`.
* **Google**: botón "Continuar con Google" con `google_sign_in`.
* **Recuperación de contraseña**: envía correo con `sendPasswordResetEmail`.
* Los errores de Firebase se traducen a español en
  `lib/core/errors/auth_error_message.dart`.

> El perfil se guarda en Firestore (`users/{uid}`) y la sesión persiste entre
> arranques. Para probar el registro primero habilita **Email/Password** en
> consola → *Authentication → Sign-in method*.

---

## Flujo principal

```
Bienvenida → Registro / Login → Inicio
  → Detalle del restaurante → Confirmar turno → Mi turno
```

Navegación inferior:

| Tab | Contenido |
|-----|-----------|
| **Inicio** | Saludo, búsqueda, categorías, cerca de ti, menor espera |
| **Explorar** | Mapa con todos los restaurantes, filtros por zona, lista y ruta |
| **Mi turno** | Turno activo, progreso, cómo llegar, cancelar |
| **Perfil** | Actividad, historial, configuración, cerrar sesión |

---

## Pantallas

1. **Bienvenida / Splash** — marca, eslogan y CTA
2. **Login / Registro** — autenticación real con Firebase Auth
3. **Inicio** — explorar restaurantes cercanos + filtros
4. **Detalle** — disponibilidad, promos, favoritos, unirse a la fila, mapa
5. **Confirmar turno** — personas + confirmación
6. **Mi turno** — posición, estimado dinámico, cancelar
7. **Notificaciones** — turnos y promociones
8. **Promociones** — ofertas de restaurantes
9. **Perfil** — datos reales, actividad y ajustes
10. **Historial** — atendidos / cancelados / no presentados
11. **Mapa de ruta** — camino a pie con instrucciones
12. **Explorar mapa** — todos los locales en Mérida
13. **Editar perfil** — nombre, teléfono, colonia y foto (Firestore)
14. **Favoritos** — restaurantes guardados en la base de datos

---

## Identidad visual

| Token | Valor |
|-------|--------|
| Azul petróleo | `#123B50` |
| Turquesa | `#19B5A5` |
| Verde menta | `#D9F5ED` |
| Fondo | `#F4F6F8` / `#F2F6F8` |
| Alerta | `#FF9F43` |
| Tipografía | Inter (cuerpo) · Poppins (títulos) |

UI redondeada, sombras suaves y componentes reutilizables.

**Logo**: `img/Minimalist_app_logo_Tu_Turno_6a4845dd_2K.jpg` (maestro) →
`assets/img/logo.png` en la app e `ic_launcher.png` en el escritorio del
teléfono (Android/iOS). Regenerar con `tools/gen_icons.ps1`.

---

## Documentación

| Documento | Contenido |
|-----------|-----------|
| [`docs/RUBRICA_9_PUNTOS.md`](docs/RUBRICA_9_PUNTOS.md) | Arquitectura, datos, APIs, UI, seguridad, testing, permisos, versiones y liberaciones |
| [`docs/DATOS_FIRESTORE.md`](docs/DATOS_FIRESTORE.md) | Esquema, reglas y siembra de Firestore |
| [`docs/SEGURIDAD_OWASP.md`](docs/SEGURIDAD_OWASP.md) | Mapeo OWASP Mobile Top 10 |
| [`CHANGELOG.md`](CHANGELOG.md) | Historial y estrategia SemVer |

---

## Datos y mapa

> Detalle completo del esquema, reglas y siembra en
> [`docs/DATOS_FIRESTORE.md`](docs/DATOS_FIRESTORE.md).

**Fuente de verdad: Cloud Firestore** (proyecto `tuturno-f6ea9`)

| Colección | Contenido | Reglas |
|-----------|-----------|--------|
| `users/{uid}` | Perfil (nombre, correo, teléfono, colonia, foto) | solo el dueño |
| `users/{uid}/turns/current` | Turno activo | solo el dueño |
| `users/{uid}/history/{id}` | Visitas terminadas | solo el dueño |
| `users/{uid}/notifications/{id}` | Notificaciones | solo el dueño |
| `users/{uid}/favorites/{id}` | Restaurantes favoritos | solo el dueño |
| `queues/{restaurantId}` | **Fila compartida** (personas + espera) | lectura/escritura autenticada |
| `restaurants/{id}` | Catálogo (60 restaurantes) | solo lectura (se siembra con la CLI) |
| `promotions/{id}` | Promociones | solo lectura (se siembra con la CLI) |

- Si una colección está vacía o no hay red, la app usa el **catálogo
  embebido** (`lib/data/restaurants_catalog.dart`) → funciona offline.
- Las tiempos de espera se actualizan en **tiempo real** para todos los
  usuarios: quien se une o cancela su turno incrementa/disminuye el documento
  de la fila con una transacción.

Sembrar / actualizar el catálogo y las filas iniciales:

```bash
firebase login   # una sola vez
dart run tool/seed_catalog.dart
```

Local:

- **60 restaurantes reales** repartidos en Centro, Montejo, Altabrisa, García Ginerés, Norte y Sur
- Coordenadas GPS, distancia desde Plaza Grande, horarios y descripciones
- Catálogo generado en `lib/data/restaurants_catalog.dart`
- Script regenerable: `python tools/gen_restaurants.py`
- Mapas: **flutter_map** + OpenStreetMap
- Rutas a pie: API pública **OSRM**
- Origen demo del usuario: Plaza Grande (`20.9671, -89.6237`); se sustituye
  por el **GPS real** al conceder el permiso

### Colores de marcadores (Explorar)

| Color | Significado |
|-------|-------------|
| Turquesa | ≤ 15 min de espera |
| Naranja | ≤ 30 min |
| Rojo | > 30 min |

---

## Estructura del proyecto

```
lib/
  main.dart                 # Firebase + Provider + sesión (SessionBinder)
  firebase_options.dart     # Generado por FlutterFire CLI
  core/                     # Validadores, errores, navegación (go_router) y DI (get_it)
  theme/                    # Colores, tipografía, radios, sombras
  models/                   # Restaurant, Turn, Promotion, Notification, AppUser, QueueState
  data/
    repositories/           # Auth/Turn/Queue/Catalog/Favorites (interfaces + Firestore + memoria)
    mock_data.dart          # Catálogo demo local (respaldo offline)
    restaurants_catalog.dart
  state/                    # MVVM: AuthViewModel (Firebase) + AppState (catálogo/cola)
  services/                 # location_service (permisos + GPS), route_service (OSRM)
  widgets/                  # Botones, cards, badges, logo, filtros...
  screens/                  # Todas las pantallas (incluye Perfil y Favoritos)
assets/img/logo.png         # Logo maestro (icono + marca en la app)
test/
  fakes/                    # FakeAuthRepository (tests sin Firebase)
  core/ state/ models/ data/  # Pruebas unitarias y de widgets (67)
integration_test/
  app_flow_test.dart        # Flujo completo (requiere dispositivo/emulador)
releases/
  TuTurno-v1.2.0.apk        # APK firmado de distribución
tool/
  seed_catalog.dart         # Siembra restaurantes/promociones/filas en Firestore
tools/
  gen_restaurants.py        # Genera el catálogo
  gen_icons.ps1             # Regenera logo e iconos (Android + iOS)
img/                        # Imagen maestra del logo (2048×2048)
```

---

## Dependencias principales

| Paquete | Uso |
|---------|-----|
| `provider` + `get_it` | Estado global (MVVM) e inyección de dependencias |
| `firebase_core` · `firebase_auth` · `cloud_firestore` | Sesión real y base de datos con **persistencia offline** |
| `google_sign_in` | Acceso con cuenta de Google |
| `go_router` | Navegación con rutas nombradas y guard de sesión |
| `permission_handler` · `geolocator` | Permisos en tiempo de ejecución y ubicación real |
| `google_fonts` | Inter / Poppins |
| `flutter_map` + `latlong2` | Mapas |
| `http` | Rutas OSRM |
| `url_launcher` | Abrir Google Maps |

---

## Estados de un turno

1. Esperando  
2. Próximo  
3. Llamado  
4. Atendido  
5. Cancelado  
6. No presentado  

En **Mi turno** hay chips demo para simular cambios de estado. Con repositorio
compartido la fila avanza con los datos reales de `queues/{id}`; en modo demo
(sin repositorio) avanza sola cada pocos segundos.

---

## Notas técnicas

- Proyecto Android + iOS (`com.tuturno.tu_turno`)
- Internet requerido para tiles del mapa, rutas, imágenes y sincronización
- **Backend: Firebase** — autenticación, perfil, turnos, historial,
  notificaciones, filas compartidas y catálogo en Cloud Firestore, con
  persistencia offline (la app lee de caché local y encola escrituras sin red)
- Catálogo de restaurantes embebido en la app: respaldo **sin conexión** si
  Firestore está vacío o no hay red
- Tiempos de espera **reales y compartidos** entre usuarios
  (`queues/{restaurantId}` con transacciones); la simulación aleatoria solo
  aplica en modo demostración/sin repositorio (pruebas)
- Estrategia de versiones **SemVer** → ver [`CHANGELOG.md`](CHANGELOG.md)
- CI en GitHub Actions: `flutter analyze` + `flutter test` + build de release

---

## Comandos útiles

```bash
flutter pub get
flutter analyze
flutter test
flutter test integration_test/app_flow_test.dart   # requiere emulador/dispositivo
flutter run -d chrome
```

Regenerar catálogo de restaurantes:

```bash
python tools/gen_restaurants.py
```

Regenerar el logo y los iconos de escritorio (Android/iOS):

```powershell
powershell -ExecutionPolicy Bypass -File tools\gen_icons.ps1
```

---

## Autor / repo

- Repositorio: [https://github.com/WolfSlayer04/tuTurno](https://github.com/WolfSlayer04/tuTurno)
- Producto: **Tu Turno** — filas virtuales para restaurantes en Mérida, Yucatán

---

## Licencia

Proyecto académico / demo. Úsalo y adáptalo libremente para aprendizaje o portafolio.
