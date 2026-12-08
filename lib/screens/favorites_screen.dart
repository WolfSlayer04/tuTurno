import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/primary_button.dart';
import '../widgets/restaurant_card.dart';

/// Lista de restaurantes favoritos del usuario.
///
/// Los favoritos se guardan en Firestore (`users/{uid}/favorites`) y aquí se
/// muestran en tiempo real: agregar o quitar un favorito desde la tarjeta del
/// restaurante se refleja de inmediato.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final favorites = state.restaurants
        .where((r) => state.isFavorite(r.id))
        .toList(growable: false);

    return Scaffold(
      backgroundColor: AppColors.lightGray,
      appBar: AppBar(
        backgroundColor: AppColors.lightGray,
        elevation: 0,
        foregroundColor: AppColors.primary,
        title: Text(
          'Restaurantes favoritos',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ),
      body: SafeArea(
        child: favorites.isEmpty
            ? _EmptyFavorites(onExplore: () => context.go('/explore'))
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                itemCount: favorites.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final restaurant = favorites[index];
                  return RestaurantCard(
                    restaurant: restaurant,
                    showFavoriteButton: true,
                    onTap: () => context.push('/restaurant/${restaurant.id}'),
                  );
                },
              ),
      ),
    );
  }
}

class _EmptyFavorites extends StatelessWidget {
  const _EmptyFavorites({required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.favorite_border_rounded,
              size: 54,
              color: AppColors.turquoise,
            ),
            const SizedBox(height: 14),
            Text(
              'Aún no tienes favoritos',
              style: GoogleFonts.poppins(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Toca el corazón de cualquier restaurante para guardarlo aquí.\n'
              'Se sincroniza con tu cuenta en todos tus dispositivos.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 13.5, color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Explorar restaurantes',
              onPressed: onExplore,
            ),
          ],
        ),
      ),
    );
  }
}
