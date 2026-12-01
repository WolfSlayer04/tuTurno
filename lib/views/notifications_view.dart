import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/repositories/notification_repository.dart';
import '../theme/app_colors.dart';
import '../viewmodels/notifications_view_model.dart';
import '../widgets/notification_card.dart';

class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

  static Route<void> route() {
    return MaterialPageRoute(
      builder: (context) => ChangeNotifierProvider(
        create: (context) => NotificationsViewModel(
          notifications: context.read<NotificationRepository>(),
        ),
        child: const NotificationsView(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NotificationsViewModel>();
    final items = vm.items;

    return Scaffold(
      backgroundColor: AppColors.lightGray,
      appBar: AppBar(
        title: const Text('Notificaciones'),
        backgroundColor: AppColors.white,
        actions: [
          TextButton(
            onPressed: vm.markAllRead,
            child: const Text('Marcar leídas'),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Row(
              children: NotificationsViewModel.filters.map((f) {
                final selected = vm.filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: selected,
                    onSelected: (_) => vm.setFilter(f),
                    selectedColor: AppColors.primary,
                    labelStyle: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.white : AppColors.darkGray,
                    ),
                    backgroundColor: AppColors.lightGray,
                    side: BorderSide.none,
                    showCheckmark: false,
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(
                      'No hay notificaciones',
                      style: GoogleFonts.inter(color: AppColors.muted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return NotificationCard(
                        notification: item,
                        onTap: () => vm.markRead(item.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
