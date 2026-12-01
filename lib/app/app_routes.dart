import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/local/local_database.dart';
import '../data/repositories/session_repository.dart';
import '../services/auth_service.dart';
import '../viewmodels/architecture_view_model.dart';
import '../viewmodels/auth_view_model.dart';
import '../views/architecture_view.dart';
import '../views/login_view.dart';
import '../views/main_shell_view.dart';
import '../views/register_view.dart';
import '../views/welcome_view.dart';

/// Tabla central de rutas. Las pantallas internas siguen empujando
/// su propio route; el flujo de cuenta pasa por estos nombres.
class AppRoutes {
  static const welcome = '/';
  static const login = '/login';
  static const register = '/register';
  static const shell = '/app';
  static const architecture = '/arquitectura';

  static Route<dynamic> onGenerate(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return MaterialPageRoute(
          settings: settings,
          builder: (context) => ChangeNotifierProvider(
            create: (context) => LoginViewModel(
              auth: context.read<AuthService>(),
              session: context.read<SessionRepository>(),
            ),
            child: const LoginView(),
          ),
        );
      case register:
        return MaterialPageRoute(
          settings: settings,
          builder: (context) => ChangeNotifierProvider(
            create: (context) => RegisterViewModel(
              auth: context.read<AuthService>(),
              session: context.read<SessionRepository>(),
            ),
            child: const RegisterView(),
          ),
        );
      case shell:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const MainShellView(),
        );
      case architecture:
        return MaterialPageRoute(
          settings: settings,
          builder: (context) => ChangeNotifierProvider(
            create: (context) => ArchitectureViewModel(
              database: LocalDatabase.instance,
              session: context.read<SessionRepository>(),
            ),
            child: const ArchitectureView(),
          ),
        );
      case welcome:
      default:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const WelcomeView(),
        );
    }
  }
}
