import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../services/location_service.dart';
import '../state/app_state.dart';
import '../state/auth_viewmodel.dart';
import '../theme/app_colors.dart';
import '../widgets/primary_button.dart';

/// Perfil de usuario.
///
/// Todos los datos que se muestran aquí provienen de la **base de datos**:
///  * identidad y foto → `users/{uid}` (Firestore, en tiempo real),
///  * actividad → turnos, historial y notificaciones del usuario,
///  * ubicación → GPS real (con permisos) o la colonia del perfil.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final auth = context.watch<AuthViewModel>();
    final profile = auth.profile;
    final photo = profile?.photoUrl;

    // Datos reales de la actividad del usuario.
    final visits = state.history.length;
    final visitedPlaces = state.history.map((t) => t.restaurantId).toSet().length;
    final unread = state.unreadCount;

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
                    foregroundImage:
                        photo == null || photo.isEmpty ? null : NetworkImage(photo),
                    onForegroundImageError:
                        photo == null || photo.isEmpty ? null : (_, __) {},
                    child: Text(
                      profile?.initials ??
                          (state.userFullName.isNotEmpty
                              ? state.userFullName[0]
                              : 'U'),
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
                          profile?.displayName ?? state.userFullName,
                          style: GoogleFonts.poppins(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          profile?.email ?? state.userEmail,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                        if (profile?.phone != null &&
                            profile!.phone!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            profile.phone!,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                        if (profile?.createdAt != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Miembro desde ${_monthYear(profile!.createdAt!)}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.turquoise,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Editar perfil',
              onPressed: () => context.push('/profile/edit'),
            ),
            const SizedBox(height: 24),
            _SectionTitle('Mi actividad'),
            const SizedBox(height: 10),
            _ProfileTile(
              icon: Icons.confirmation_number_outlined,
              title: 'Turnos activos',
              subtitle: state.activeTurn != null
                  ? '1 turno en curso'
                  : 'Sin turnos activos',
              onTap: () => state.setBottomIndex(2),
            ),
            _ProfileTile(
              icon: Icons.history_rounded,
              title: 'Historial de turnos',
              subtitle: '$visits visitas · $visitedPlaces restaurantes',
              onTap: () => context.push('/history'),
            ),
            _ProfileTile(
              icon: Icons.notifications_none_rounded,
              title: 'Notificaciones',
              subtitle: unread > 0 ? '$unread sin leer' : 'Todo leído',
              onTap: () => context.push('/notifications'),
            ),
            _ProfileTile(
              icon: Icons.favorite_border_rounded,
              title: 'Restaurantes favoritos',
              subtitle: state.favoriteIds.isEmpty
                  ? 'Toca el corazón de un restaurante'
                  : '${state.favoriteIds.length} guardados',
              onTap: () => context.push('/favorites'),
            ),
            const SizedBox(height: 20),
            _SectionTitle('Configuración'),
            const SizedBox(height: 10),
            _ProfileTile(
              icon: Icons.location_on_outlined,
              title: 'Ubicación',
              subtitle: _locationLabel(state),
              onTap: () => _showLocationSheet(context, state),
            ),
            _ProfileTile(
              icon: Icons.lock_outline_rounded,
              title: 'Privacidad',
              subtitle: 'Cómo usamos tus datos',
              onTap: () => _showInfoDialog(
                context,
                title: 'Privacidad',
                body:
                    'Tu nombre, correo, teléfono, colonia y foto se guardan '
                    'en Firestore bajo tu cuenta y solo tú puedes leerlos '
                    '(reglas de seguridad por usuario).\n\n'
                    'Tu ubicación GPS se usa para ordenar los restaurantes '
                    'por cercanía y trazar la ruta a pie; nunca se comparte '
                    'con otros usuarios.\n\n'
                    'Puedes eliminar la app en cualquier momento: los datos '
                    'dejan de sincronizarse al cerrar sesión.',
              ),
            ),
            _ProfileTile(
              icon: Icons.help_outline_rounded,
              title: 'Ayuda y soporte',
              subtitle: 'Escríbenos si algo falla',
              onTap: () => _showInfoDialog(
                context,
                title: 'Ayuda y soporte',
                body:
                    'Equipo 3 · Grupo 10C IDGS\n'
                    'Universidad Tecnológica Metropolitana\n\n'
                    'Correo: soporte@tuturno.app\n'
                    'Horario: lunes a viernes de 9:00 a 18:00.\n\n'
                    'Si un turno no aparece, verifica tu conexión: la app '
                    'guarda los cambios en cola y los sincroniza al volver '
                    'la red.',
              ),
            ),
            _ProfileTile(
              icon: Icons.description_outlined,
              title: 'Términos y condiciones',
              onTap: () => _showInfoDialog(
                context,
                title: 'Términos y condiciones',
                body:
                    'Tu Turno es un prototipo académico de filas virtuales '
                    'para restaurantes de Mérida.\n\n'
                    '1. La cuenta es personal e intransferible.\n'
                    '2. Los turnos se otorgan por orden de llegada y pueden '
                    'cancelarse sin costo.\n'
                    '3. No se realizan cobros dentro de la aplicación.\n'
                    '4. Los datos se usan únicamente para operar la fila y '
                    'mostrar promociones.',
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () async {
                await context.read<AuthViewModel>().signOut();
                if (!context.mounted) return;
                // El guard del router redirige; se va al inicio de sesión.
                context.go('/welcome');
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

  static String _monthYear(DateTime date) {
    const months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  static String _locationLabel(AppState state) {
    final access = state.locationAccess;
    if (access == null) return 'Sin permiso pedido aún · ${state.location}';
    switch (access) {
      case LocationAccess.granted:
        return state.isLocationPrecise
            ? 'GPS activo · ${state.location}'
            : 'Ubicación aproximada · ${state.location}';
      case LocationAccess.denied:
        return 'Permiso denegado · ${state.location}';
      case LocationAccess.permanentlyDenied:
        return 'Permiso bloqueado · abrir ajustes';
      case LocationAccess.serviceDisabled:
        return 'GPS del dispositivo apagado';
      case LocationAccess.unavailable:
        return 'Sin señal · ${state.location}';
    }
  }

  static void _showLocationSheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ubicación',
                style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _locationLabel(state),
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Lat ${state.userLatitude.toStringAsFixed(4)}, '
                'Lng ${state.userLongitude.toStringAsFixed(4)}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Volver a pedir ubicación',
                onPressed: () async {
                  Navigator.of(sheetContext).pop();
                  await state.retryLocation();
                },
              ),
              const SizedBox(height: 10),
              SecondaryButton(
                label: 'Abrir ajustes del sistema',
                onPressed: () async {
                  Navigator.of(sheetContext).pop();
                  await state.openLocationSettings();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _showInfoDialog(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
        content: SingleChildScrollView(
          child: Text(
            body,
            style: GoogleFonts.inter(fontSize: 13.5, height: 1.5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      );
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
