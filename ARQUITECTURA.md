# Tu Turno — arquitectura, datos, red, UI, seguridad, pruebas y liberación

Guía de la app **Tu Turno** (`com.tuturno.tu_turno`): filas virtuales para restaurantes en Mérida, Yucatán. Cada sección explica el concepto y dónde vive en este repositorio.

Versión de producto: `1.0.0+1` (`pubspec.yaml`). Instalador: `dist/tu-turno-1.0.0.apk`.

```
Vista  →  ViewModel  →  Repositorio / Servicio  →  Hive o HTTPS
```

La vista dibuja. El viewmodel prepara el estado de la pantalla. El repositorio guarda turnos, cuentas y catálogo. El servicio autentica o pide una ruta. `AppScope` crea cada objeto una vez.

---

## 1. Arquitectura de software

Una arquitectura separa **qué se muestra**, **qué decide la pantalla** y **de dónde salen los datos**. Así una pantalla no abre la base ni arma URLs, y un cambio de mapa o de login no reescribe toda la UI.

### Capas de Tu Turno

| Capa | Carpeta | Responsabilidad |
|------|---------|-----------------|
| Presentación | `lib/views`, `lib/widgets` | Widgets, textos, gestos |
| Estado de pantalla | `lib/viewmodels` | Búsqueda, filtros, turno activo, errores |
| Dominio de datos | `lib/models` | `Restaurant`, `Turn`, `Promotion`, `WalkingRoute` |
| Acceso a datos | `lib/data/repositories` | Catálogo, sesión, turnos, avisos, promos |
| Infraestructura | `lib/data/local`, `lib/core/network`, `lib/services` | Hive, HTTP, auth, rutas a pie |
| Composición | `lib/app`, `lib/main.dart` | Arranque, inyección, rutas con nombre |

`main.dart` abre Hive y monta `TuTurnoApp`. `AppScope` construye repositorios, servicios y viewmodels. `MaterialApp` usa `AppTheme.light` y `AppRoutes.onGenerate`.

### Provider

[Provider](https://pub.dev/packages/provider) publica objetos en el árbol de widgets.

- `Provider<T>` entrega un servicio que no redibuja solo (`ApiClient`, `AuthService`, `RouteService`).
- `ChangeNotifierProvider` entrega un objeto que llama `notifyListeners()` cuando cambian la fila, la sesión o el mapa.
- La vista lee con `context.watch` (se redibuja) o `context.read` (una acción, sin escuchar).

`lib/app/app_scope.dart` arma un `MultiProvider`. Las pantallas de login y registro crean su viewmodel en la ruta, porque viven solo mientras esa página está abierta.

### MVVM

**Model – View – ViewModel.**

- **Model:** `lib/models` y los repositorios. Un `Turn` sabe serializarse a JSON para Hive. No conoce widgets.
- **View:** `lib/views`. `HomeView`, `ExploreView`, `MyTurnView` no calculan hashes ni llaman a OSRM.
- **ViewModel:** `lib/viewmodels`. `HomeViewModel` filtra restaurantes. `AuthViewModel` llama a `AuthService` y guarda el mensaje de error. Extiende `ChangeNotifier`.

Ejemplo de corte: pulsar «Unirse a la fila» en la vista llama al viewmodel; el viewmodel pide el alta a `TurnRepository`; el repositorio escribe en Hive y notifica; la vista de «Mi turno» se redibuja porque escucha ese notifier.

### BLoC (y por qué aquí no está)

**BLoC** (Business Logic Component) parte el mismo problema en **eventos** y **estados** inmutables, casi siempre con `flutter_bloc`:

```dart
// Forma típica. Tu Turno no usa este paquete.
on<JoinQueue>((event, emit) async {
  emit(state.copyWith(status: QueueStatus.joining));
  final turn = await repository.join(event.restaurantId);
  emit(state.copyWith(status: QueueStatus.waiting, turn: turn));
});
```

La vista solo hace `context.read<QueueBloc>().add(JoinQueue(...))` y pinta `BlocBuilder`.

| | Provider + ChangeNotifier | BLoC |
|--|--|--|
| Unidad | Métodos y campos mutables | Evento entra, estado sale |
| Redibujo | `notifyListeners()` | `emit` de un estado nuevo |
| Prueba | Llamar el método y leer campos | Enviar evento y esperar estados |
| Cuándo encaja | Pantallas con un flujo claro, como esta app | Muchos eventos concurrentes, varios equipos |

BLoC haría el mismo corte. En Tu Turno cada pantalla ya tiene un viewmodel y el estado cabe en un `ChangeNotifier`. Meter `flutter_bloc` duplicaría esa capa sin cambiar el producto.

### Otras formas que se suelen comparar

- **MVC.** El controlador recibe el toque y actualiza el modelo y la vista. En Flutter se deforma porque el framework ya reconstruye la vista.
- **MVP.** El presenter habla con una interfaz de la vista. Es el antecesor directo de MVVM; el viewmodel sustituye al presenter y la vista observa.
- **Clean Architecture.** Añade casos de uso entre viewmodel y repositorio, y entidades que no dependen de Hive ni de JSON. Tiene sentido si el mismo dominio se sirve desde una API y desde disco con reglas grandes. Aquí el repositorio ya es esa frontera.
- **Redux.** Un solo store y acciones puras. Útil si muchas pantallas lejanas comparten un estado global. Aquí el estado compartido (sesión, turno, catálogo) son unos pocos `ChangeNotifier` en `AppScope`.

### Regla práctica

Una vista no importa `http`, `Hive` ni arma la URL de OSRM. Un repositorio no importa `BuildContext`. Si una función necesita las dos cosas, está en la capa equivocada.

---

## 2. Almacenamiento, bases de datos y offline

### Qué guarda Tu Turno

`lib/data/local/local_database.dart` abre tres cajas **Hive** al arrancar:

| Caja | Clave | Contenido |
|------|--------|-----------|
| `accounts` | correo normalizado | nombre, sal, hash. Nunca la contraseña |
| `session` | `current` | token aleatorio, correo, nombre |
| `turns` | correo | turno activo e historial (`Turn.toJson`) |

El catálogo de 60 restaurantes está en código (`lib/data/restaurants_catalog.dart`), generado por `tools/gen_restaurants.py`. No hace falta red para listar locales. Los tiempos de espera se simulan en memoria dentro de los repositorios.

Sin red siguen funcionando cuenta, sesión, historial y la lista. La ruta a pie real pide OSRM; si falla, el mapa usa una recta entre Plaza Grande y el restaurante.

### Hive

Hive es un almacén **clave-valor** en el dispositivo. No tiene tablas ni SQL. Se abre con `Hive.initFlutter()` y `openBox`. Los valores de esta app son `Map` y listas, que Hive persiste en archivos de la app.

Encaja con offline de un solo teléfono: la fila de Ana no tiene que verse en el teléfono de Luis. Cerrar sesión borra la caja de sesión; la cuenta y el historial de ese correo permanecen.

Limitaciones: no hay consultas por índice compuestas, no hay sincronización entre dispositivos y el archivo es legible en un teléfono rooteado. Por eso la contraseña no se escribe: solo sal y hash.

### SharedPreferences, SQLite, Isar, Drift

- **shared_preferences.** Pares pequeños (tema, un flag). No sustituye un historial de turnos.
- **sqlite / sqflite / drift.** SQL en el teléfono: filtros, joins, migraciones. Mejor si el historial crece y se consulta por fecha, restaurante y estado. Drift genera el acceso a partir de tablas Dart.
- **Isar u ObjectBox.** Bases embebidas con objetos e índices. Misma idea que Hive, con consultas más ricas.

Hive alcanza porque las lecturas son «la cuenta de este correo» y «los turnos de este correo».

### MySQL (y PostgreSQL)

MySQL vive en un **servidor**, no en el APK. La app hablaría por HTTPS con un API propio:

```
Teléfono  --HTTPS/JSON-->  API  -->  MySQL
```

Ahí sí hay filas compartidas: el restaurante y todos los comensales ven la misma cola, con transacciones (`SELECT … FOR UPDATE` o una cola en el servidor) para que dos personas no tomen el mismo turno. Hace falta autenticación, copias de seguridad y que el teléfono tolere estar offline (cola local y reintento).

Esta entrega no incluye ese backend. El repositorio de turnos es el punto donde se cambiaría «escribe en Hive» por «POST al API y luego refleja en Hive».

### Firestore

Cloud Firestore es una base de documentos en Firebase, con escucha en tiempo real:

```dart
FirebaseFirestore.instance
    .collection('restaurants')
    .doc(restaurantId)
    .collection('queue')
    .snapshots();
```

Encaja con la fila en vivo entre varios teléfonos sin escribir un servidor. Las reglas de seguridad deben exigir `request.auth != null` y que cada quien escriba solo su turno. Offline, el SDK guarda una caché y sincroniza al volver la red.

No está enlazado: sin `google-services.json` el build de Android falla. El diseño local (documentos por correo, turno activo, historial) se parece a esas colecciones para poder migrar.

### Cómo elegir

| Necesidad | Pieza |
|-----------|--------|
| Cuenta e historial en este teléfono | Hive (hoy) |
| Preferencia de un ajuste | shared_preferences |
| Consultas locales grandes | Drift o Isar |
| Una sola cola para todo el restaurante | MySQL/PostgreSQL detrás de un API, o Firestore |
| Modo avión | Siempre una copia local; la nube es la réplica |

---

## 3. Consumo de APIs, networking y protocolos

### Piezas en el repo

- `lib/core/network/api_client.dart` — GET JSON, solo `https`, tiempo límite de 10 s, `User-Agent: TuTurno/1.0 (educativo)`.
- `lib/core/network/api_exception.dart` — error de red traducido, sin traza cruda en la UI.
- `lib/services/route_service.dart` — arma la URL de OSRM y convierte la respuesta en `WalkingRoute`.
- `url_launcher` — abre Google Maps con un enlace `https`.

El mapa (`flutter_map`) descarga teselas de OpenStreetMap por HTTPS. Eso no pasa por `ApiClient`; lo hace el plugin. Android igual prohíbe HTTP claro.

### Protocolos, de abajo hacia arriba

| Capa | Qué es | En Tu Turno |
|------|--------|-------------|
| IP | Direcciones y rutas | Lo resuelve el sistema |
| TCP | Conexión fiable | Base de HTTP |
| TLS | Cifrado y certificado del servidor | Obligatorio: el cliente rechaza lo que no sea `https` |
| HTTP/1.1 | Verbos, códigos, cabeceras | `GET` con `Accept: application/json` |
| JSON | Cuerpo | `jsonDecode` y un `Map<String, dynamic>` |
| REST | Recursos y verbos | OSRM expone un recurso de ruta; un API propio usaría `POST /turns` |

`ApiClient.getJson` ni abre el socket si el esquema no es `https`. Un `http://` lanza `ApiException` dentro del proceso. Códigos fuera de 200–299 también son error. El cuerpo tiene que ser un objeto JSON, no una lista suelta ni HTML.

OSRM público (perfil a pie) es la única API externa de datos. El perfil va en una lista blanca (`foot`) para no interpolar texto del usuario dentro de la ruta.

### Otros estilos

- **GraphQL.** Un endpoint y una consulta que pide campos. Útil si la pantalla de detalle y la de lista piden recortes distintos del mismo restaurante.
- **gRPC.** HTTP/2 y protobuf. Contratos estrictos entre app y backend, más habitual en servicios internos.
- **WebSocket.** Canal abierto para empujar «tu turno avanzó» sin que el teléfono pregunte cada pocos segundos. Hoy el avance de la fila es un temporizador local.
- **MQTT.** El mismo aviso, pensado para muchos dispositivos pequeños. Sobrado para esta app.

### Fallos de red

Tiempo de espera, certificado inválido, 4xx/5xx y JSON inesperado se convierten en `ApiException`. La pantalla de ruta sigue usable con la línea recta. No se reintenta en bucle: un fallo muestra el respaldo y el usuario puede volver a pedir la ruta.

### Qué no va en el cliente

La URL base, si algún día hay API propio, sale de configuración de compilación, no escrita junto a una contraseña. No hay API keys en el código. OSRM demo es público y no lleva secreto.

---

## 4. Tema, widgets, inyección, rutas, componentes, servicios y repositorios

### Tema

`lib/theme/` concentra la identidad:

- `app_colors.dart` — petróleo `#123B50`, turquesa, menta, fondo, alerta.
- `app_radii.dart` — esquinas.
- `app_theme.dart` — `ThemeData` Material 3, `ColorScheme`, texto Inter (cuerpo) y Poppins (títulos) vía `google_fonts`.

`MaterialApp.theme` es `AppTheme.light`. Los widgets leen `Theme.of(context)` y `AppColors` para no repetir hexadecimales. No hay tema oscuro: una sola `ThemeData` basta para esta entrega. Añadirlo sería un segundo `ThemeData` y `themeMode`.

### Widgets de Flutter y componentes propios

Flutter arma la UI con widgets inmutables. Los de Material (`Scaffold`, `NavigationBar`, `FilledButton`, `TextField`) salen del tema. Encima hay piezas de producto en `lib/widgets/`:

| Widget | Uso |
|--------|-----|
| `PrimaryButton` | Acciones principales |
| `SoftCard` | Superficie con sombra suave |
| `SearchField` | Búsqueda de restaurantes |
| `RestaurantCard` | Ficha de local |
| `PromotionCard` / `NotificationCard` | Promos y avisos |
| `QueueStatusChip` / `WaitTimeBadge` / `QueueProgressBar` | Estado de la fila |
| `PartySizeSelector` | Número de personas |
| `BottomNav` | Cuatro pestañas |

Un componente propio recibe datos ya listos y un callback (`onPressed`). No abre repositorios.

### Inyección de dependencias

No hay `get_it` ni `injectable`. La composición es manual y visible en `AppScope`:

1. Se crean repositorios y servicios en `initState`.
2. Cada viewmodel recibe por constructor lo que necesita (`TurnRepository`, `AuthService`, …).
3. `MultiProvider` los publica.
4. `dispose` cierra notifiers y el `ApiClient`.

Las pruebas pueden construir `AuthService(session: fake)` sin levantar la app. Un localizador global ocultaría ese grafo.

Login y registro usan un `ChangeNotifierProvider` de ruta: el viewmodel nace con la página y muere con ella, y aun así recibe `AuthService` y `SessionRepository` ya creados.

### Rutas

`lib/app/app_routes.dart` nombra el flujo de cuenta:

| Nombre | Pantalla |
|--------|----------|
| `/` | Bienvenida |
| `/login` | Inicio de sesión |
| `/register` | Registro |
| `/app` | Cascarón con las pestañas |
| `/arquitectura` | Pantalla que resume seguridad y capas |

`onGenerateRoute` devuelve un `MaterialPageRoute`. Lo que no coincide vuelve a bienvenida.

Detalle, confirmar turno, historial, promos y mapa de ruta se abren con `Navigator.push` desde la pantalla que los origina, porque llevan el restaurante o el turno en el constructor. No hace falta una ruta con nombre para cada uno.

### Servicios

Un servicio es una acción que no es «una tabla»:

- `AuthService` — registro, acceso, tope de intentos, cierre de sesión. Misma forma de métodos que Firebase Auth.
- `RouteService` — pide la geometría a pie y la traduce a pasos.
- `FirebaseLogin` — texto y fragmento del SDK, sin importar `firebase_auth`.

### Repositorios

El repositorio es la única puerta a un conjunto de datos:

- `SessionRepository` — usuario en curso.
- `TurnRepository` — alta, avance, cancelación, historial, y aviso asociado.
- `RestaurantRepository` — catálogo y tiempos simulados.
- `PromotionRepository`, `NotificationRepository` — listas de la sesión.

La vista no decide si el turno sale de Hive o de una lista en memoria. Mañana el mismo método puede leer Firestore y la vista no cambia.

---

## 5. Código seguro, mecanismos, Firebase y OWASP Mobile Top 10

Lista viva en `lib/core/security/owasp_mobile.dart` (OWASP Mobile Top 10, 2024). La pantalla Perfil → Arquitectura la muestra.

### Qué hace la app

- **Contraseña.** Mínimo 8 caracteres, con letra y número (`InputValidator`). Se guarda sal por cuenta y 4000 rondas de SHA-256 (`PasswordHasher`). La comparación no se detiene en el primer carácter distinto.
- **Cuentas inexistentes.** Si el correo no está, se hashea igual con una sal fija para no responder más rápido y revelar que no existe. El mensaje de fallo es el mismo si el correo o la clave están mal.
- **Intentos.** Tras 5 fallos de ese correo, el acceso se bloquea hasta reabrir la app (el contador está en memoria).
- **Sesión.** Token aleatorio en Hive. Cerrar sesión borra el token. La contraseña no viaja a ningún servidor propio.
- **Entrada.** Correo, nombre y perfil de ruta se validan antes de usarse.
- **Red.** Solo HTTPS en `ApiClient`. `android:usesCleartextTraffic="false"` y `network_security_config.xml`.
- **Respaldo.** `android:allowBackup="false"` para que un backup del sistema no se lleve las cajas.
- **Depuración.** `debugShowCheckedModeBanner: false`. Los `debugPrint` de fallo de disco no muestran la contraseña.
- **Binario.** Se puede ofuscar el release (comando en la sección 9). El secreto no está en el APK.

SHA-256 repetido no es un KDF moderno. En producción lo sustituye **Firebase Auth (scrypt)** o **Argon2id** en un servidor. El comentario de `PasswordHasher` lo deja escrito a propósito.

### Firebase Authentication

`lib/services/firebase_login.dart` describe el reemplazo, sin depender del SDK:

1. Crear el proyecto Firebase y descargar `google-services.json` (ese archivo no se sube si contiene el proyecto real; el de plantilla tampoco está en el repo).
2. Registrar la app `com.tuturno.tu_turno`.
3. Activar el proveedor correo/contraseña.
4. Llamar `Firebase.initializeApp()` antes de `runApp`.
5. Cambiar el cuerpo de `AuthService` por `signInWithEmailAndPassword`, `createUserWithEmailAndPassword` y `signOut`, y guardar el ID token, no la clave.

Mientras no exista el JSON de Google, enlazar `firebase_auth` rompe el build de Android. Por eso el login de esta entrega es local y la interfaz ya usa los nombres del SDK.

### OWASP Mobile Top 10 (2024) aplicado

| ID | Riesgo | Control en Tu Turno |
|----|--------|---------------------|
| M1 | Uso indebido de credenciales | No hay claves en el código. La sesión guarda un token, no la contraseña |
| M2 | Cadena de suministro | Versiones fijadas en `pubspec.yaml` / `pubspec.lock`. No se descarga código al ejecutar |
| M3 | Autenticación insegura | Política de clave, mensaje único de fallo, tope de intentos |
| M4 | Validación insuficiente | Correo, nombre y perfil OSRM se revisan; el perfil está en una lista |
| M5 | Comunicación insegura | Solo HTTPS; Android bloquea HTTP claro |
| M6 | Privacidad | Cuenta en el dispositivo. No se envían correo ni clave a un servidor propio |
| M7 | Protección del binario | Ofuscación opcional. La clave no se guarda en claro |
| M8 | Mala configuración | `allowBackup` en falso, tráfico claro prohibido, sin banner de debug |
| M9 | Almacenamiento inseguro | Hive guarda sal y hash. Cerrar sesión borra el token |
| M10 | Criptografía insuficiente | Sal y 4000 rondas. Producción: scrypt de Firebase o Argon2id |

Controles que un release de tienda añadiría: certificado pinning si hubiera API propio, Play Integrity, reglas de Firestore, y borrar el contador de intentos en almacenamiento seguro solo si el producto lo pide. El pinning mal puesto deja a los usuarios fuera cuando rota el certificado; no se activa contra OSRM público.

### Firma y secretos

La clave de subida (keystore) y `android/key.properties` **no van a git**. Están en `.gitignore`. Quien clona el repo compila en release con la clave debug hasta que cree la suya. El APK de `dist/` ya va firmado con la clave local de esta máquina.

---

## 6. Pruebas

### Unitarias

Prueban una función sin pintar widgets ni abrir red. `test/security_test.dart`:

- la contraseña corta se rechaza y `clave123` se acepta;
- el correo mal formado se rechaza;
- el hash no es la contraseña y solo coincide con la misma sal.

```bash
flutter test test/security_test.dart
```

Un viewmodel se prueba igual: se le pasa un repositorio falso, se llama `join()`, se espera el turno o el error. No hace falta un emulador.

### De widgets

Prueban un trozo de UI en un entorno falso. `test/widget_test.dart` monta `TuTurnoApp` y busca los textos «Tu Turno» y «Comenzar». `pumpWidget` construye el árbol; `find.text` y `tap` simulan al usuario.

Sirven para un botón deshabilitado, un mensaje de validación o un chip de estado. No abren OSRM ni el mapa real.

### De integración

Recorren varios widgets, o la app entera, como una persona. En Flutter se usa el paquete `integration_test` (no está en este `pubspec`):

```bash
flutter test integration_test/app_test.dart
```

Un caso de esta app sería: bienvenida → registro → inicio → detalle → confirmar → ver «Mi turno». Eso exige dispositivo o emulador y, si el caso pide mapa, red.

| Tipo | Qué fija | Velocidad | Ejemplo en el repo |
|------|----------|-----------|--------------------|
| Unitaria | Regla de negocio | Milisegundos | `test/security_test.dart` |
| Widget | Un árbol de widgets | Rápida | `test/widget_test.dart` |
| Integración | Un flujo de pantallas | Lenta | Aún no hay carpeta `integration_test/` |

`flutter analyze` revisa estilo y tipos; no sustituye a las pruebas. `flutter test` corre unitarias y de widgets.

---

## 7. Permisos

Android solo declara lo que la app usa. En `android/app/src/main/AndroidManifest.xml`:

- `android.permission.INTERNET` — teselas, OSRM y, si se abre, Google Maps.

No hay `ACCESS_FINE_LOCATION` ni `ACCESS_COARSE_LOCATION`. El origen del usuario es Plaza Grande (`20.9671, -89.6237`), fijo en el demo. Pedir GPS sin usarlo solo añade un diálogo y un dato sensible.

Tampoco hay cámara, contactos, almacenamiento compartido ni notificaciones push del sistema. Los avisos son una lista dentro de la app.

El bloque `<queries>` no es un permiso de peligro. Desde Android 11 hace falta declarar que la app puede resolver enlaces `https` y `geo` para `url_launcher`. Sin eso, «abrir en mapas» no ve aplicaciones.

iOS pediría las mismas ideas en `Info.plist` (`NSLocationWhenInUseUsageDescription` solo si hubiera GPS). Hoy la app de iOS no pide ubicación.

Permisos peligrosos (ubicación, cámara) se piden en el momento del uso, con una frase que diga para qué. Un rechazo deja el flujo en el dato local, no cierra la app.

---

## 8. Versiones

Flutter guarda **nombre** y **número de build** en un solo campo de `pubspec.yaml`:

```yaml
version: 1.0.0+1
```

| Parte | Valor actual | Android | iOS |
|-------|----------------|---------|-----|
| Nombre | `1.0.0` | `versionName` | `CFBundleShortVersionString` |
| Build | `1` | `versionCode` | `CFBundleVersion` |

`android/app/build.gradle.kts` los toma de Flutter: `versionName = flutter.versionName` y `versionCode = flutter.versionCode`. No se duplican en Gradle.

### Estrategia

**SemVer** para el nombre que ve la persona:

- **MAJOR** (`2.0.0`) — cambia un flujo que ya no se parece al anterior (por ejemplo, la fila pasa a ser solo en servidor y las cuentas locales dejan de valer).
- **MINOR** (`1.1.0`) — capacidad nueva compatible (promos reales, tema oscuro).
- **PATCH** (`1.0.1`) — corrección.

El número después de `+` sube en **cada** binario que se entrega, aunque el nombre no cambie. Play Store exige un `versionCode` mayor que el anterior. No se reutiliza.

Ejemplo de la siguiente corrección: `1.0.1+2`. Ejemplo de una pantalla nueva: `1.1.0+3`.

Se puede forzar en el build sin editar el archivo:

```bash
flutter build apk --release --build-name=1.0.1 --build-number=2
```

Ramas: `main` es lo que se puede instalar. Una etiqueta `v1.0.0` marca el commit de ese APK. Los números del `pubspec`, del nombre del archivo `dist/tu-turno-1.0.0.apk` y de la etiqueta deben coincidir.

Dependencias: `pubspec.lock` fija lo que se compiló. Actualizar un paquete es un cambio deliberado (`flutter pub outdated`), no un efecto colateral del build.

---

## 9. Liberaciones (APK firmado y App Bundle)

### Dos artefactos

| Artefacto | Comando | Para qué |
|-----------|---------|----------|
| **APK** | `flutter build apk --release` | Instalar directo (este repo, `dist/`) |
| **AAB** (Android App Bundle) | `flutter build appbundle --release` | Subir a Play Store. Google genera los APK por dispositivo |

El APK de distribución es **universal**: incluye las ABI que Flutter empaqueta (arm64, armeabi-v7a, x86_64) para que un solo archivo sirva en teléfonos y emuladores. Play prefiere el AAB porque cada usuario baja solo su ABI.

APK por arquitectura, más livianos, si hiciera falta:

```bash
flutter build apk --release --split-per-abi
```

### Firma

Un APK de release va firmado. Sin `android/key.properties`, Gradle usa la clave **debug** (el proyecto arranca, pero esa clave no sirve para Play ni para actualizar una instalación hecha con otra clave).

Con keystore de subida:

1. Crear la clave (una vez), fuera de git:

```bash
keytool -genkeypair -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

2. `android/key.properties` (también fuera de git):

```properties
storePassword=***
keyPassword=***
keyAlias=upload
storeFile=upload-keystore.jks
```

`storeFile` se resuelve desde `android/app/`. `android/app/build.gradle.kts` crea `signingConfigs.release` solo si ese archivo existe.

3. Compilar y copiar:

```bash
flutter build apk --release
```

Salida de Gradle: `build/app/outputs/flutter-apk/app-release.apk`.  
Copia versionada para compartir: `dist/tu-turno-1.0.0.apk`.

La carpeta `build/` sigue en `.gitignore`. `dist/` es la que se sube. La clave `.jks` no se sube: perderla impide actualizar la app con la misma firma, y filtrarla permite publicar binarios que el teléfono acepta como esta app.

Ofuscación y símbolos (opcional, guarda el archivo de símbolos para leer fallos):

```bash
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

Ese directorio de símbolos tampoco se versiona.

### Comprobar el APK

```bash
flutter build apk --release
```

En el teléfono: ajustes → instalar apps desconocidas para el gestor de archivos, abrir el APK. Actualizar encima solo funciona si la firma es la misma.

Identidad del paquete: `com.tuturno.tu_turno`. Nombre visible: Tu Turno. `minSdk` lo marca el SDK de Flutter; `targetSdk` y `compileSdk` están en 36.

### Play Store (cuando toque)

```bash
flutter build appbundle --release
```

El `.aab` se sube a una pista interna. Play App Signing puede quedar con la clave de Google y la de subida se usa solo para entregar el bundle. Políticas extra: ficha de la app, política de privacidad (la cuenta está en el dispositivo), clasificación de contenido y, si más adelante hay GPS o cuentas de Google, los formularios de datos.

### iOS

No hay IPA en este repositorio. El equivalente es un archivo firmado con un certificado de distribución de Apple y un perfil de aprovisionamiento, archivado desde Xcode (`flutter build ipa`). El número de versión sale del mismo `pubspec.yaml`.

---

## Mapa rápido de archivos

| Tema | Dónde |
|------|--------|
| Arranque | `lib/main.dart` |
| Provider / MVVM | `lib/app/app_scope.dart`, `lib/viewmodels/`, `lib/views/` |
| Rutas | `lib/app/app_routes.dart` |
| Tema y widgets | `lib/theme/`, `lib/widgets/` |
| Hive | `lib/data/local/local_database.dart` |
| Repositorios | `lib/data/repositories/` |
| HTTPS y OSRM | `lib/core/network/`, `lib/services/route_service.dart` |
| Auth, hash, OWASP, Firebase | `lib/services/auth_service.dart`, `lib/services/firebase_login.dart`, `lib/core/security/` |
| Permisos | `android/app/src/main/AndroidManifest.xml` |
| Versión | `pubspec.yaml` (`1.0.0+1`) |
| Firma release | `android/app/build.gradle.kts` + `android/key.properties` local |
| APK | `dist/tu-turno-1.0.0.apk` |
| Pruebas | `test/security_test.dart`, `test/widget_test.dart` |
