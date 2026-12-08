import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

/// Punto 7 de la rúbrica: **permisos en tiempo de ejecución**.
///
/// `permission_handler` muestra el diálogo del sistema y `geolocator` obtiene
/// la coordenada. Si el usuario deniega (o el servicio está apagado) la app
/// sigue funcionando con la ubicación por defecto de Mérida.
class LocationService {
  LocationService({
    this.timeout = const Duration(seconds: 12),
  });

  final Duration timeout;

  /// Solicita el permiso de ubicación en uso y devuelve la coordenada actual.
  ///
  /// Nunca lanza: cualquier fallo se traduce en `null` para que la UI caiga
  /// a la ubicación por defecto.
  Future<GeoPosition?> locate() async {
    final permission = await _ensurePermission();
    if (permission != LocationAccess.granted) return null;

    // Precisa primero; si falla, la última conocida (sin red/GPS débil).
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      ).timeout(timeout);
      return GeoPosition(
        latitude: position.latitude,
        longitude: position.longitude,
        isPrecise: true,
      );
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition();
      if (last == null) return null;
      return GeoPosition(
        latitude: last.latitude,
        longitude: last.longitude,
        isPrecise: false,
      );
    }
  }

  /// Pide el permiso sin obtener la coordenada (para mostrar el estado en la
  /// UI de perfil).
  Future<LocationAccess> requestPermission() => _ensurePermission();

  Future<LocationAccess> _ensurePermission() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationAccess.serviceDisabled;
      }

      final status = await Permission.locationWhenInUse.request();
      if (status.isGranted) return LocationAccess.granted;
      if (status.isPermanentlyDenied) return LocationAccess.permanentlyDenied;
      return LocationAccess.denied;
    } catch (_) {
      // Entorno sin soporte (tests, web sin plugin): se degrada sin lanzar.
      return LocationAccess.unavailable;
    }
  }

  /// Abre la configuración de la app para conceder el permiso manualmente.
  Future<bool> openSettings() => openAppSettings();
}

/// Resultado del pedido de permiso de ubicación.
enum LocationAccess {
  granted,
  denied,
  permanentlyDenied,
  serviceDisabled,
  unavailable,
}

/// Coordenada ya obtenida.
class GeoPosition {
  const GeoPosition({
    required this.latitude,
    required this.longitude,
    required this.isPrecise,
  });

  final double latitude;
  final double longitude;

  /// `false` cuando proviene de la última ubicación conocida (menos exacta).
  final bool isPrecise;
}
