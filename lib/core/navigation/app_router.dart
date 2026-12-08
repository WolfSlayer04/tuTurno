// Tu Turno — Configuración de rutas (go_router).
//
// La navegación usa `go_router` con `StatefulShellRoute.indexedStack` para el
// shell de 4 pestañas (Home / Explorar / Mi turno / Perfil) y un guard de
// sesión que reenvía a /login si el usuario no está autenticado.
//
// La navegación imperativa (`Navigator.push`) se sustituye por:
//   * `context.go(...)`  — cambiar de ruta (reemplaza, p.ej. login → home)
//   * `context.push(...)` — apilar encima (p. ej. detalle sobre la pestaña)
//   * `context.pop()`    — retroceder (igual que Navigator.pop)
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../screens/confirm_turn_screen.dart';
import '../../screens/edit_profile_screen.dart';
import '../../screens/explore_screen.dart';
import '../../screens/favorites_screen.dart';
import '../../screens/history_screen.dart';
import '../../screens/home_screen.dart';
import '../../screens/login_screen.dart';
import '../../screens/main_shell.dart';
import '../../screens/map_route_screen.dart';
import '../../screens/my_turn_screen.dart';
import '../../screens/notifications_screen.dart';
import '../../screens/profile_screen.dart';
import '../../screens/promotions_screen.dart';
import '../../screens/restaurant_detail_screen.dart';
import '../../screens/register_screen.dart';
import '../../screens/welcome_screen.dart';
import '../../state/auth_viewmodel.dart';

/// Constructor del [GoRouter] — separado para poder inyectar un
/// [AuthViewModel] falso en los tests widget sin tocar Firebase.
GoRouter createAppRouter({
  required AuthViewModel authViewModel,
  List<NavigatorObserver> observers = const [],
}) {
  return GoRouter(
    initialLocation: '/welcome',
    refreshListenable: authViewModel,
    observers: observers,
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final signedIn = authViewModel.isAuthenticated;
      final isAuthRoute = location == '/login' || location == '/register';

      // 1) Rutas protegidas: sin sesión → login.
      if (!signedIn && !isAuthRoute && location != '/welcome') {
        return '/login';
      }
      // 2) Con sesión: no volver a welcome/login/register.
      if (signedIn && (isAuthRoute || location == '/welcome')) {
        return '/home';
      }
      return null; // sin cambios
    },
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(
                'Ruta no encontrada\n${state.uri.toString()}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/home'),
                child: const Text('Ir al inicio'),
              ),
            ],
          ),
        ),
      ),
    ),
    routes: [
      GoRoute(path: '/welcome', builder: (context, state) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),

      // Shell con 4 pestañas (estado conservado con indexedStack).
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/explore',
              builder: (context, state) => const ExploreScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/my-turn',
              builder: (context, state) => const MyTurnScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ]),
        ],
      ),

      // Rutas apiladas sobre el shell (push/pop con animación nativa).
      GoRoute(
        path: '/restaurant/:id',
        builder: (context, state) =>
            RestaurantDetailScreen(restaurantId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/confirm-turn/:id',
        builder: (context, state) =>
            ConfirmTurnScreen(restaurantId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/map',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is! MapRouteArgs) {
            return const SizedBox.shrink();
          }
          return MapRouteScreen(
            restaurantName: extra.restaurantName,
            restaurantAddress: extra.restaurantAddress,
            destinationLat: extra.destinationLat,
            destinationLng: extra.destinationLng,
            imageUrl: extra.imageUrl,
          );
        },
      ),
      GoRoute(
        path: '/history',
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/favorites',
        builder: (context, state) => const FavoritesScreen(),
      ),
      GoRoute(
        path: '/promotions',
        builder: (context, state) => const PromotionsScreen(),
      ),
    ],
  );
}
