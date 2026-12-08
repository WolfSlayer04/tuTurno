# Seguridad — Mapeo OWASP Mobile Top 10 (2024)

Estado real de las medidas de seguridad de **Tu Turno**, con evidencia en el
código. Referencia: [OWASP Mobile Top 10](https://owasp.org/www-project-mobile-top-10/).

> Documento complementario: [`RUBRICA_9_PUNTOS.md`](RUBRICA_9_PUNTOS.md),
> sección 5.

---

## M1 — Uso incorrecto de la plataforma

| Medida | Estado | Evidencia |
|---|---|---|
| Solo permisos necesarios (`INTERNET`, ubicación precisa/aproximada) | ✅ | `android/app/src/main/AndroidManifest.xml` |
| Permisos de ubicación explicados en iOS | ✅ | `ios/Runner/Info.plist` (`NSLocationWhenInUseUsageDescription`, …) |
| Permisos solicitados en tiempo de ejecución, con opción de denegar | ✅ | `lib/services/location_service.dart` (`permission_handler` + `geolocator`) |
| Degradación segura si se deniega | ✅ | `AppState.initLocation()` conserva la ubicación de Mérida |
| Validación de entradas en el cliente | ✅ | `lib/core/utils/validators.dart` |

## M2 — Almacenamiento inseguro

| Medida | Estado | Evidencia |
|---|---|---|
| Sin contraseñas, tokens ni secretos en almacenamiento local | ✅ | La sesión la gestiona el SDK de Firebase Auth |
| Sin `SharedPreferences` para datos sensibles | ✅ | No se usa `shared_preferences` (dependencia retirada) |
| Copia de seguridad deshabilitada | ✅ | `android:allowBackup="false"` y `android:fullBackupContent="false"` |
| Perfil y turnos con reglas de acceso por dueño | ✅ | `firestore.rules` |
| Cifrado en tránsito y en reposo | ✅ | TLS + cifrado gestionado por Firebase |

## M3 — Comunicaciones inseguras

| Medida | Estado | Evidencia |
|---|---|---|
| Todo el tráfico por HTTPS | ✅ | OSRM, OpenStreetMap, Unsplash y Firebase usan TLS |
| Cleartext bloqueado explícitamente | ✅ | `android:usesCleartextTraffic="false"` |
| Configuración de red explícita | ✅ | `android/app/src/main/res/xml/network_security_config.xml` |
| Anclas de confianza del sistema | ✅ | `<certificates src="system" />` |
| Certificate pinning | ⏳ | Solo tendría sentido con una API propia |

## M4 — Autenticación insuficiente

| Medida | Estado | Evidencia |
|---|---|---|
| Autenticación real con backend | ✅ | `FirebaseAuthRepository` (correo/contraseña + Google) |
| Proveedor Correo/Contraseña habilitado | ✅ | Verificado contra Identity Toolkit (`INVALID_LOGIN_CREDENTIALS`) |
| Política de contraseña (8+, letras y números) | ✅ | `Validators.password` |
| Confirmación de contraseña | ✅ | `Validators.confirmPassword` |
| Recuperación de contraseña por correo | ✅ | `sendPasswordResetEmail` |
| Sesión persistida y cierre de sesión real | ✅ | `AuthViewModel` + `signOut` |
| MFA / bloqueo por intentos | ⏳ | Requiere Identity Platform (plan de pago) |

## M5 — Criptografía insuficiente

| Medida | Estado | Evidencia |
|---|---|---|
| Cifrado en tránsito (TLS) | ✅ | HTTPS en todos los endpoints |
| Hash de contraseñas fuera del cliente | ✅ | Firebase Authentication; la app nunca ve el hash |
| Sin criptografía casera | ✅ | Solo APIs de plataforma/Firebase |
| Reglas de mínimo privilegio en la base de datos | ✅ | `firestore.rules` |

## M6 — Código inseguro

| Medida | Estado | Evidencia |
|---|---|---|
| Sin `print`/logs sensibles en producción | ✅ | `flutter_lints` (`avoid_print`) |
| Parseo defensivo de respuestas JSON | ✅ | `RouteService` y `fromMap` tolerantes |
| Errores sin filtrar detalles internos | ✅ | `lib/core/errors/auth_error_message.dart` |
| Code signing de release con keystore propio | ✅ | `android/app/build.gradle.kts` + `upload-keystore.jks` |
| Minificación y reducción de recursos | ✅ | R8 (`isMinifyEnabled`, `isShrinkResources`) |
| Ofuscación Dart | ⏳ | Opcional: `--obfuscate --split-debug-info` |

## M7 — Mala configuración

| Medida | Estado | Evidencia |
|---|---|---|
| `debugShowCheckedModeBanner: false` | ✅ | `lib/main.dart` |
| Clave de Firebase restringida por paquete | ✅ | `google-services.json` (`com.tuturno.tu_turno`) |
| Release firmado con llaves de producción | ✅ | Keystore `Equipo 3 - Proyecto UTM`, verificado con `apksigner` |
| `usesCleartextTraffic="false"` + `networkSecurityConfig` | ✅ | `AndroidManifest.xml` |
| Activity exportada solo la principal | ✅ | `android:exported="true"` únicamente en `MainActivity` |

## M8 — Suplantación de código

| Medida | Estado | Evidencia |
|---|---|---|
| `android:exported` explícito | ✅ | `AndroidManifest.xml` |
| Firma verificable del APK | ✅ | `apksigner verify --print-certs` |
| Verificación de integridad / detección de re-firmado | ⏳ | Play Integrity API (roadmap) |

## M9 — Ingeniería inversa

| Medida | Estado | Evidencia |
|---|---|---|
| Sin secretos embebidos en el código | ✅ | `firebase_options.dart` contiene claves públicas por diseño |
| R8 + reducción de recursos | ✅ | `android/app/build.gradle.kts`, `proguard-rules.pro` |
| Ofuscación Dart | ⏳ | No aplicada en el APK actual; comando documentado |
| Símbolos de depuración separados | ⏳ | `--split-debug-info` en el próximo release |

## M10 — Funcionalidad extra / debug

| Medida | Estado | Evidencia |
|---|---|---|
| Sin flags de debug en la UI | ✅ | Banner desactivado |
| Sin endpoints ni código muerto de depuración | ✅ | `flutter analyze` sin incidencias |
| Dependencias muertas retiradas | ✅ | `shared_preferences` y `flutter_secure_storage` eliminadas |
| Entorno configurable por `--dart-define` | ⏳ | Roadmap |

---

## Riesgos residuales priorizados

1. **Google Sign-In en release:** registrar la huella **SHA-1** del keystore de
   release en Firebase Console y volver a descargar `google-services.json`.
   El login por correo no depende de esto.
2. **MFA:** Identity Platform (plan de pago).
3. **Certificate pinning:** solo con una API propia.
4. **Play Integrity / App Check:** atestación de dispositivo.
5. **Ofuscación Dart:** `flutter build apk --release --obfuscate
   --split-debug-info=build/symbols` y conservar los símbolos.
