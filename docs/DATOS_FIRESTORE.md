# Datos en Firestore — Tu Turno

Puntos 1, 2 y 3 de la rúbrica: los datos que ve el usuario **viven en la base
de datos**, no en listas estáticas. La UI solo conoce interfaces
(`TurnRepository`, `QueueRepository`, `CatalogRepository`), de modo que el
mismo código funciona con Firebase en producción y con implementaciones en
memoria en las pruebas.

## Esquema

```text
users/{uid}                          perfil (nombre, correo, teléfono, foto)
users/{uid}/turns/current            turno activo
users/{uid}/history/{turnId}         turnos terminados (atendido, cancelado…)
users/{uid}/notifications/{id}       notificaciones
queues/{restaurantId}                fila compartida del restaurante
restaurants/{id}                     catálogo de restaurantes (solo lectura)
promotions/{id}                      promociones (solo lectura)
```

### `queues/{restaurantId}`

```json
{
  "restaurantId": "r12",
  "peopleWaiting": 4,
  "waitMinutes": 16,
  "queueStatus": "open",
  "updatedAt": "2026-12-01T12:00:00.000"
}
```

* `waitMinutes` se deriva de `peopleWaiting` (`QueueState.waitFor`, 4 min por
  persona, mínimo 5) y `queueStatus` de la espera (`busy` > 40 min).
* Quien se une o cancela actualiza el documento **con transacción**
  (`FirestoreQueueRepository`), así dos usuarios simultáneos no se pisan.
* Todos los clientes escuchan con `snapshots()`: los tiempos de espera son
  los mismos para todos, en tiempo real.

### `users/{uid}/…`

Los turnos y notificaciones se escriben en *fire-and-forget*: sin red,
Firestore encola la escritura y el `snapshots()` la refleja al reconectar
(persistencia y caché ilimitada habilitadas en `main.dart`).

## Catálogo con respaldo local

`FirestoreCatalogRepository.load()`:

1. Lee `restaurants` y `promotions`.
2. Si `restaurants` está vacía (nunca se sembró) o falla la lectura → devuelve
   el catálogo embebido (`restaurants_catalog.dart` + `MockData.promotions`).

La app **nunca** se queda sin datos, con o sin conexión.

## Reglas (`firestore.rules`)

| Colección | Lectura | Escritura |
|-----------|---------|-----------|
| `users/{uid}/**` | dueño | dueño |
| `queues/{id}` | autenticado | autenticado (sin borrado) |
| `restaurants/{id}` · `promotions/{id}` | autenticado | denegado |
| cualquier otra | denegado | denegado |

El catálogo **no** se escribe desde la app: se siembra con credenciales
administrativas (CLI) y se edita desde la consola de Firebase, sin publicar
una nueva versión de la app.

## Sembrar el catálogo

```bash
firebase login                # una sola vez (scope cloud-platform)
dart run tool/seed_catalog.dart
```

Sube 60 restaurantes, 6 promociones y 60 documentos de fila iniciales. Es
idempotente: puede ejecutarse cuantas veces se quiera (upsert con `PATCH`).

## Cómo se inyecta

```dart
// main.dart — producción
runApp(TuTurnoApp(
  locationService: LocationService(),
  turnRepository: FirestoreTurnRepository(),
  queueRepository: FirestoreQueueRepository(),
  catalogRepository: FirestoreCatalogRepository(),
));

// tests — nunca se toca Firebase
TuTurnoApp(authRepository: FakeAuthRepository(), turnRepository: InMemoryTurnRepository())
```

`AppState` recibe los repositorios por constructor; si son `null` (pruebas o
modo invitado) conserva el comportamiento de demostración. La vinculación con
la sesión la hace `_SessionBinder` → `AppState.bindUser(uid)`.
