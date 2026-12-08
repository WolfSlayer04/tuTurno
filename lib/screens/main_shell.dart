import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/turn.dart';
import '../state/app_state.dart';
import '../widgets/bottom_nav.dart';

/// Shell de las 4 pestañas (Home / Explorar / Mi turno / Perfil).
///
/// Recibe el [StatefulNavigationShell] de `go_router` (StatefulShellRoute):
/// el estado de cada pestaña se conserva con `indexedStack` y la navegación
/// entre pestañas es responsabilidad del router (`goBranch`).
///
/// `AppState.bottomIndex` sigue siendo la fuente de verdad para el resto de
/// la app (p. ej. el banner de turno activo hace `setBottomIndex(2)`): este
/// shell lo sincroniza con el router en el siguiente frame.
class MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final targetIndex = state.bottomIndex;
    final currentIndex = navigationShell.currentIndex;

    // Si el índice de AppState cambió desde fuera (banner de turno activo,
    // tile de perfil, etc.), sincronizamos el router en el siguiente frame.
    if (targetIndex != currentIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) navigationShell.goBranch(targetIndex);
      });
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNav(
        currentIndex: currentIndex,
        hasActiveTurn: state.activeTurn?.status.isActive ?? false,
        onTap: (index) {
          // Mantiene AppState y el router consistentes entre sí.
          state.setBottomIndex(index);
          if (index != navigationShell.currentIndex) {
            navigationShell.goBranch(index);
          }
        },
      ),
    );
  }
}
