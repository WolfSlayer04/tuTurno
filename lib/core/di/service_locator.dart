// Tu Turno — Service Locator (get_it).
//
// Registra los servicios del patrón capa por capa:
//   repositorio (AuthRepository) → caso de uso (AuthViewModel) → UI.
// La UI solo conoce los ViewModels (MVVM), nunca los repositorios
// concretos ni Firebase directamente.
import 'package:get_it/get_it.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/firebase_auth_repository.dart';
import '../../state/auth_viewmodel.dart';

final GetIt locator = GetIt.instance;

/// Registra los servicios de la app. Llamar una sola vez en `main()`
/// (y en los tests con un repositorio falso antes de montar el widget).
void setupServiceLocator({
  AuthRepository? authRepository,
}) {
  // Registro idempotente: si ya hay una instancia (tests), se respeta.
  if (locator.isRegistered<AuthRepository>()) {
    locator.unregister<AuthRepository>();
    locator.unregister<AuthViewModel>();
  }

  locator.registerSingleton<AuthRepository>(
    authRepository ?? FirebaseAuthRepository(),
  );

  // AuthViewModel es Listenable: el router de go_router lo usa como
  // refreshListenable para re-evaluar el guard de sesión.
  locator.registerLazySingleton<AuthViewModel>(
    () => AuthViewModel(locator<AuthRepository>()),
  );
}
