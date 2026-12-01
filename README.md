# Tu Turno

Aplicación móvil Flutter de **filas virtuales** para restaurantes en **Mérida, Yucatán**.

> **Eslogan:** Tu tiempo vale más que esperar.

Tu Turno no es una app de reservaciones tradicionales: el usuario se incorpora a una fila existente, consulta su posición y tiempo estimado, y aprovecha el tiempo mientras llega su turno.

---

## Características

- Bienvenida, login y registro (demo: cualquier correo/contraseña)
- Inicio con restaurantes cercanos, categorías y menor tiempo de espera
- **Explorar con mapa** (OpenStreetMap) + 60 restaurantes reales de Mérida
- Detalle de restaurante, promociones y unirse a la fila
- Confirmación de turno con selector de personas
- **Mi turno** con posición, estimado dinámico y progreso de fila
- Mapa de ruta a pie (OSRM) con pasos y apertura en Google Maps
- Notificaciones, promociones, perfil e historial de turnos
- Datos dinámicos: tiempos de espera y avance de fila simulados en vivo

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

### Login

La cuenta se crea en el teléfono. La contraseña no se guarda: solo una sal y un hash. Hay que usar al menos 8 caracteres, con una letra y un número. Al cerrar la app, la sesión y el historial de ese correo siguen en Hive.

Google y la recuperación por correo quedan para Firebase Auth. Sin `google-services.json` el SDK no se enlaza; la pantalla Arquitectura muestra el reemplazo.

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
2. **Login / Registro** — autenticación demo
3. **Inicio** — explorar restaurantes cercanos
4. **Detalle** — disponibilidad, promos, unirse a la fila, mapa
5. **Confirmar turno** — personas + confirmación
6. **Mi turno** — posición, estimado dinámico, cancelar
7. **Notificaciones** — turnos y promociones
8. **Promociones** — ofertas de restaurantes
9. **Perfil** — actividad y ajustes
10. **Historial** — atendidos / cancelados / no presentados
11. **Mapa de ruta** — camino a pie con instrucciones
12. **Explorar mapa** — todos los locales en Mérida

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

---

## Datos y mapa

- **60 restaurantes reales** repartidos en Centro, Montejo, Altabrisa, García Ginerés, Norte y Sur
- Coordenadas GPS, distancia desde Plaza Grande, horarios y descripciones
- Catálogo generado en `lib/data/restaurants_catalog.dart`
- Script regenerable: `python tools/gen_restaurants.py`
- Mapas: **flutter_map** + OpenStreetMap
- Rutas a pie: API pública **OSRM**
- Origen demo del usuario: Plaza Grande (`20.9671, -89.6237`)

### Colores de marcadores (Explorar)

| Color | Significado |
|-------|-------------|
| Turquesa | ≤ 15 min de espera |
| Naranja | ≤ 30 min |
| Rojo | > 30 min |

---

## Estructura del proyecto

Arquitectura **MVVM** con **Provider**. La vista dibuja. El viewmodel prepara la pantalla. El repositorio y los servicios guardan datos y hablan con la red. `AppScope` crea cada objeto una vez. `AppRoutes` nombra el flujo de cuenta.

BLoC haría el mismo corte con eventos y estados. Aquí `ChangeNotifier` alcanza: cada pantalla ya tiene su viewmodel.

```
lib/
  main.dart                 # Abre Hive y arranca
  app/app_scope.dart        # Inyección de dependencias
  app/app_routes.dart       # /, /login, /register, /app, /arquitectura
  theme/                    # Colores, tipografía, radios
  core/network/             # ApiClient: solo HTTPS
  core/security/            # Validación, hash, OWASP
  data/local/               # Hive
  data/repositories/
  viewmodels/
  views/
  services/                 # AuthService, RouteService
  widgets/
tools/
  gen_restaurants.py
```

| Tema | Dónde |
|------|--------|
| MVVM + Provider | `lib/views`, `lib/viewmodels`, `lib/app/app_scope.dart` |
| Offline con Hive | `lib/data/local/local_database.dart` |
| Red HTTPS | `lib/core/network/api_client.dart` |
| Tema, rutas, DI, widgets, servicios, repositorios | `lib/theme`, `lib/app/app_routes.dart`, `lib/widgets`, `lib/services` |
| Login, Firebase y OWASP | `lib/services/auth_service.dart` y Perfil → Arquitectura y seguridad |

Hive está en el teléfono. MySQL iría en un servidor. Firestore sincronizaría la fila entre varios dispositivos. Esta entrega no tiene backend propio.

---

## Dependencias principales

| Paquete | Uso |
|---------|-----|
| `provider` | Enlace entre vistas y viewmodels |
| `google_fonts` | Inter / Poppins |
| `flutter_map` + `latlong2` | Mapas |
| `http` | GET HTTPS al router OSRM |
| `url_launcher` | Abrir Google Maps |
| `hive` / `hive_flutter` | Cuentas, sesión y turnos offline |
| `crypto` | Hash de la contraseña con sal |

---

## Estados de un turno

1. Esperando  
2. Próximo  
3. Llamado  
4. Atendido  
5. Cancelado  
6. No presentado  

En **Mi turno** hay chips demo para simular cambios de estado. La fila también avanza sola cada pocos segundos.

---

## Notas técnicas

- Proyecto Android + iOS (`com.tuturno.tu_turno`)
- Internet para teselas del mapa, rutas e imágenes. Sin red, la ruta a pie es una recta y la cuenta sigue en Hive
- Android rechaza HTTP claro (`network_security_config.xml`, `allowBackup=false`)
- El login de producción se cambia por Firebase Auth; el archivo `lib/services/firebase_login.dart` muestra las llamadas

---

## Comandos útiles

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Regenerar catálogo de restaurantes:

```bash
python tools/gen_restaurants.py
```

---

## Documentación de arquitectura y APK

La guía completa (arquitectura, datos, red, UI, seguridad, pruebas, permisos, versiones y liberación) está en [ARQUITECTURA.md](ARQUITECTURA.md).

El instalador Android listo para compartir está en `dist/tu-turno-1.0.0.apk` (APK universal firmado, `com.tuturno.tu_turno`, versión `1.0.0+1`).

---

## Autor / repo

- Repositorio: [https://github.com/WolfSlayer04/tuTurno](https://github.com/WolfSlayer04/tuTurno)
- Producto: **Tu Turno** — filas virtuales para restaurantes en Mérida, Yucatán

---

## Licencia

Proyecto académico / demo. Úsalo y adáptalo libremente para aprendizaje o portafolio.
