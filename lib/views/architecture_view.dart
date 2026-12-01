import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../core/security/owasp_mobile.dart';
import '../services/firebase_login.dart';
import '../theme/app_colors.dart';
import '../viewmodels/architecture_view_model.dart';

class ArchitectureView extends StatelessWidget {
  const ArchitectureView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ArchitectureViewModel>();

    return Scaffold(
      backgroundColor: AppColors.lightGray,
      appBar: AppBar(
        backgroundColor: AppColors.lightGray,
        title: Text(
          'Arquitectura',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vm.hiveOpen ? 'Hive abierto' : 'Hive no iniciado',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${vm.accounts} cuenta(s) en el dispositivo · ${vm.sessionEmail}',
                  style: GoogleFonts.inter(color: const Color(0xFFD7F4EE), fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _Block(
            index: '1',
            title: 'Arquitectura: MVVM + Provider',
            body:
                'La vista dibuja y reenvía el toque. El viewmodel prepara el estado. El repositorio guarda los datos. Provider publica esos objetos desde AppScope.',
            detail:
                'BLoC sería el mismo corte con eventos (JoinQueue) y estados. Aquí ChangeNotifier basta: cada pantalla tiene su viewmodel y notifyListeners redibuja solo a quien la observa.',
          ),
          const _Block(
            index: '2',
            title: 'Almacenamiento offline con Hive',
            body:
                'Cuentas, token de sesión y turnos quedan en el teléfono. Al cerrar la app, la cuenta sigue y el historial de ese correo también.',
            detail:
                'MySQL viviría en un servidor, detrás de una API. Firestore sincronizaría la fila entre varios teléfonos. Hive no necesita red: es la base local de esta entrega.',
          ),
          const _Block(
            index: '3',
            title: 'Red: HTTPS, JSON y OSRM',
            body:
                'RouteService pide la caminata a router.project-osrm.org. ApiClient exige https, manda Accept: application/json y corta a los 10 s.',
            detail:
                'Si no hay red o el código HTTP no es 2xx, se dibuja la línea recta. El perfil de ruta solo puede ser foot, bike o car.',
          ),
          const _Block(
            index: '4',
            title: 'Tema, rutas, inyección y piezas',
            body:
                'AppTheme concentra colores y tipografía. AppRoutes nombra /, /login, /register, /app y /arquitectura. AppScope es la inyección: crea servicios y viewmodels una vez.',
            detail:
                'Widgets en lib/widgets. Servicios en lib/services. Repositorios en lib/data/repositories. La vista no construye el repositorio.',
          ),
          const _Block(
            index: '5',
            title: 'Login seguro y Firebase',
            body:
                'El registro exige 8 caracteres, letra y número. Se guarda sal + hash, nunca la clave. Entrar usa los mismos nombres que Firebase Auth.',
            detail:
                'Sin google-services.json el SDK de Firebase no se enlaza. El cambio de producción es sustituir el cuerpo de AuthService por FirebaseAuth.instance.',
          ),
          const SizedBox(height: 8),
          Text(
            'Firebase Auth, cuando haya proyecto',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          ...FirebaseLogin.steps.map(
            (step) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('· $step', style: GoogleFonts.inter(fontSize: 13, height: 1.35)),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E1C26),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              FirebaseLogin.snippet.trim(),
              style: const TextStyle(
                fontFamily: 'Consolas',
                fontSize: 12,
                height: 1.4,
                color: Color(0xFFE7EEF2),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'OWASP Mobile Top 10',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          ...owaspMobileTop10.map(
            (item) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item.id} · ${item.title}',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.how,
                    style: GoogleFonts.inter(fontSize: 13, height: 1.35, color: AppColors.darkGray),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  final String index;
  final String title;
  final String body;
  final String detail;

  const _Block({
    required this.index,
    required this.title,
    required this.body,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$index  $title',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(body, style: GoogleFonts.inter(fontSize: 13, height: 1.4)),
          const SizedBox(height: 6),
          Text(
            detail,
            style: GoogleFonts.inter(fontSize: 13, height: 1.4, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
