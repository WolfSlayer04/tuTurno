import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';

/// Panel de filtros de la lista de restaurantes (botón de la lupa/tune).
///
/// Los cambios se aplican **en vivo** sobre [AppState] (orden, zona,
/// categoría y búsqueda), por lo que la lista detrás del sheet se recorta al
/// instante; "Limpiar" restablece todo.
Future<void> showFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _FilterSheet(),
  );
}

class _FilterSheet extends StatelessWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Filtros',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                ),
              ],
            ),
            const SizedBox(height: 4),

            // -------------------------------------------------- orden --
            _SheetLabel('Ordenar por'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChip(
                  label: 'Más cercanos',
                  icon: Icons.near_me_outlined,
                  selected: state.sort == RestaurantSort.distance,
                  onTap: () => state.setSort(RestaurantSort.distance),
                ),
                _FilterChip(
                  label: 'Menor espera',
                  icon: Icons.schedule_rounded,
                  selected: state.sort == RestaurantSort.wait,
                  onTap: () => state.setSort(RestaurantSort.wait),
                ),
                _FilterChip(
                  label: 'Mejor valorados',
                  icon: Icons.star_rounded,
                  selected: state.sort == RestaurantSort.rating,
                  onTap: () => state.setSort(RestaurantSort.rating),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // --------------------------------------------------- zona --
            _SheetLabel('Zona'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final zone in AppState.zones)
                  _FilterChip(
                    label: zone,
                    selected: (state.selectedZone ?? 'Todas') == zone &&
                        zone != 'Todas',
                    onTap: () => state.setZone(zone),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // ---------------------------------------------- categoría --
            _SheetLabel('Categoría'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChip(
                  label: 'Todas',
                  selected: state.selectedCategory == null,
                  onTap: () => state.setCategory(null),
                ),
                for (final category in state.categories)
                  _FilterChip(
                    label: category,
                    selected: state.selectedCategory == category,
                    onTap: () => state.setCategory(category),
                  ),
              ],
            ),
            const SizedBox(height: 22),

            // ----------------------------------------------- acciones --
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: state.hasFilters ? state.clearFilters : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Limpiar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.turquoise,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Aplicar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.darkGray,
          ),
        ),
      );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.turquoise : AppColors.lightGray,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.turquoise : const Color(0xFFE4E7EC),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: selected ? AppColors.white : AppColors.muted,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.white : AppColors.darkGray,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
