# Releases — Tu Turno

Artefactos de distribución de la aplicación.

## APK firmado

| Dato | Valor |
|------|-------|
| Archivo | `TuTurno-v1.2.0.apk` |
| Versión | `1.2.0+2` (`versionName` 1.2.0, `versionCode` 2) |
| Tamaño | 53.8 MB (56 427 738 bytes) |
| SHA-256 del APK | `2F7AC14C25F3B8BB93C7F3B8B4D75DD181A3E54DF12091FFEEB4CCB9EC697CD4` |
| Firma | `CN=Equipo 3 - Proyecto UTM, OU=Desarrollador: Equipo 3, OU=Grupo 10C IDGS, O=Universidad Tecnologica Metropolitana, L=Merida, ST=Yucatan, C=MX` |
| SHA-256 del certificado | `DC:2C:C7:DA:FB:F2:95:0E:D5:97:A3:65:BD:60:D7:37:F9:8A:5A:AA:87:E6:AA:51:2B:47:4B:22:92:6B:B4:D3` |
| Requisito | Android 7.0 (API 24) o superior |

## Instalación

```bash
adb install -r TuTurno-v1.2.0.apk
```

O copia el APK al teléfono y ábrelo (debes permitir “Instalar apps
desconocidas” para el navegador o el gestor de archivos).

## Verificación

```powershell
Get-FileHash TuTurno-v1.2.0.apk -Algorithm SHA256
```

```powershell
$buildTools = Get-ChildItem "$env:LOCALAPPDATA\Android\Sdk\build-tools" -Directory |
  Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1

cmd /c "`"$($buildTools.FullName)\apksigner.bat`" verify --print-certs `"TuTurno-v1.2.0.apk`""
```

## Notas

* El APK está firmado con el keystore del equipo. Las actualizaciones futuras
  deben usar el mismo keystore.
* El login por correo/contraseña funciona directamente. Para **Google
  Sign-In** en release hay que registrar la huella SHA-1 del keystore en
  Firebase Console.
* La app funciona sin conexión con el catálogo embebido y la caché local de
  Firestore; el primer login y la sincronización requieren internet.
* Detalle técnico completo: [`../docs/RUBRICA_9_PUNTOS.md`](../docs/RUBRICA_9_PUNTOS.md).
* Historial de cambios: [`../CHANGELOG.md`](../CHANGELOG.md).
