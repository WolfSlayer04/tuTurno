import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/repositories/promotion_repository.dart';
import '../theme/app_colors.dart';
import '../viewmodels/promotions_view_model.dart';
import '../widgets/promotion_card.dart';
import 'restaurant_detail_view.dart';

class PromotionsView extends StatelessWidget {
  const PromotionsView({super.key});

  static Route<void> route() {
    return MaterialPageRoute(
      builder: (context) => ChangeNotifierProvider(
        create: (context) => PromotionsViewModel(
          promotions: context.read<PromotionRepository>(),
        ),
        child: const PromotionsView(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PromotionsViewModel>();
    final categories = vm.categories;
    final promos = vm.promotions;

    return Scaffold(
      backgroundColor: AppColors.lightGray,
      appBar: AppBar(
        title: const Text('Promociones'),
        backgroundColor: AppColors.white,
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Promociones para ti',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Aprovecha tu tiempo y descubre algo especial',
                    style: GoogleFonts.inter(color: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        final selected = (vm.category ?? 'Todas') == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: selected,
                          onSelected: (_) => vm.setCategory(cat),
                          selectedColor: AppColors.primary,
                          labelStyle: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? AppColors.white : AppColors.darkGray,
                          ),
                          backgroundColor: AppColors.white,
                          side: const BorderSide(color: AppColors.border),
                          showCheckmark: false,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Promociones cerca de ti',
                    style: GoogleFonts.poppins(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            sliver: SliverList.separated(
              itemCount: promos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final promo = promos[index];
                return PromotionCard(
                  promotion: promo,
                  onTap: () {
                    Navigator.of(context).push(
                      RestaurantDetailView.route(promo.restaurantId),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
