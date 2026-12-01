import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/walking_route.dart';
import '../services/route_service.dart';

class MapRouteViewModel extends ChangeNotifier {
  MapRouteViewModel({
    required this.restaurantName,
    required this.restaurantAddress,
    required this.imageUrl,
    required this.origin,
    required this.destination,
    required RouteService routes,
  }) : _routes = routes;

  final String restaurantName;
  final String restaurantAddress;
  final String? imageUrl;
  final LatLng origin;
  final LatLng destination;
  final RouteService _routes;
  bool _disposed = false;

  RouteResult? route;
  bool loading = false;
  String? error;
  bool showSteps = false;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _routes.fetchRoute(from: origin, to: destination);
      if (_disposed) return;
      route = result;
      loading = false;
      notifyListeners();
    } catch (_) {
      if (_disposed) return;
      loading = false;
      error = 'No se pudo cargar la ruta';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void toggleSteps() {
    showSteps = !showSteps;
    notifyListeners();
  }

  Future<void> openExternalMaps() async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=${origin.latitude},${origin.longitude}'
      '&destination=${destination.latitude},${destination.longitude}'
      '&travelmode=walking',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
