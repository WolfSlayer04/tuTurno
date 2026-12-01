import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../app/app_routes.dart';
import '../theme/app_colors.dart';
import '../viewmodels/profile_view_model.dart';
import '../widgets/primary_button.dart';
import 'history_view.dart';
import 'notifications_view.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();

    return Scaffold(
      backgroundColor: AppColors.lightGray,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Text(
              'Perfil',
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.mint,
                    child: Text(
                      vm.userName.isNotEmpty ? vm.userName[0] : 'A',
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vm.userFullName,
                          style: GoogleFonts.poppins(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          vm.userEmail,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Editar perfil',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Edición de perfil próximamente')),
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Mi actividad',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 10),
            _ProfileTile(
              icon: Icons.confirmation_number_outlined,
              title: 'Turnos activos',
              subtitle: vm.activeTurnSubtitle,
              onTap: vm.openMyTurn,
            ),
            _ProfileTile(
              icon: Icons.history_rounded,
              title: 'Historial de turnos',
              subtitle: vm.historySubtitle,
              onTap: () {
                Navigator.of(context).push(HistoryView.route());
              },
            ),
            _ProfileTile(
              icon: Icons.favorite_border_rounded,
              title: 'Restaurantes favoritos',
              subtitle: 'Guarda tus lugares preferidos',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Favoritos próximamente')),
                );
              },
            ),
            const SizedBox(height: 20),
            Text(
              'Configuración',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 10),
            _ProfileTile(
              icon: Icons.notifications_none_rounded,
              title: 'Notificaciones',
              onTap: () {
                Navigator.of(context).push(NotificationsView.route());
              },
            ),
            _ProfileTile(
              icon: Icons.location_on_outlined,
              title: 'Ubicación',
              subtitle: vm.location,
              onTap: () {},
            ),
            _ProfileTile(
              icon: Icons.account_tree_outlined,
              title: 'Arquitectura y seguridad',
              subtitle: 'MVVM, Hive, red, OWASP',
              onTap: () {
                Navigator.of(context).pushNamed(AppRoutes.architecture);
              },
            ),
            _ProfileTile(
              icon: Icons.lock_outline_rounded,
              title: 'Privacidad',
              subtitle: 'La contraseña no sale del teléfono',
              onTap: () {
                Navigator.of(context).pushNamed(AppRoutes.architecture);
              },
            ),
            _ProfileTile(
              icon: Icons.help_outline_rounded,
              title: 'Ayuda y soporte',
              onTap: () {},
            ),
            _ProfileTile(
              icon: Icons.description_outlined,
              title: 'Términos y condiciones',
              onTap: () {},
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () async {
                await context.read<ProfileViewModel>().signOut();
                if (!context.mounted) return;
                Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.welcome,
                  (_) => false,
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: Color(0xFFFFD4CF)),
                minimumSize: const Size(double.infinity, 52),
              ),
              child: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _ProfileTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.mint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppColors.turquoise, size: 20),
        ),
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            color: AppColors.darkGray,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.muted),
              ),
        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
      ),
    );
  }
}
