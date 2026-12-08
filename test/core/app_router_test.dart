import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tu_turno/core/navigation/app_router.dart';
import 'package:tu_turno/models/app_user.dart';
import 'package:tu_turno/screens/history_screen.dart';
import 'package:tu_turno/screens/home_screen.dart';
import 'package:tu_turno/screens/login_screen.dart';
import 'package:tu_turno/screens/register_screen.dart';
import 'package:tu_turno/screens/welcome_screen.dart';
import 'package:tu_turno/state/app_state.dart';
import 'package:tu_turno/state/auth_viewmodel.dart';

import '../fakes/fake_auth_repository.dart';

/// Monta solo el router + providers mínimos que las pantallas necesitan.
Widget _harness(GoRouter router, AuthViewModel auth) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AppState()),
      ChangeNotifierProvider<AuthViewModel>.value(value: auth),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    ),
  );
}

AppUser _user() => AppUser(
      uid: 'uid_test',
      email: 'equipo3@utm.mx',
      displayName: 'Equipo 3',
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  late FakeAuthRepository repo;
  late AuthViewModel auth;
  late GoRouter router;

  Widget build({bool signedIn = false}) {
    repo = FakeAuthRepository(user: signedIn ? _user() : null);
    auth = AuthViewModel(repo);
    router = createAppRouter(authViewModel: auth);
    return _harness(router, auth);
  }

  tearDown(() {
    router.dispose();
    auth.dispose();
    repo.dispose();
  });

  group('guard de sesión (redirect)', () {
    testWidgets('sin sesión, /home redirige a /login', (tester) async {
      await tester.pumpWidget(build());
      router.go('/home');
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
    });

    testWidgets('con sesión, /welcome redirige a /home', (tester) async {
      await tester.pumpWidget(build(signedIn: true));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
    });

    testWidgets('con sesión, /login y /register se abandonan', (tester) async {
      await tester.pumpWidget(build(signedIn: true));
      router.go('/register');
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('al cerrar sesión desde /home se vuelve a /login',
        (tester) async {
      await tester.pumpWidget(build(signedIn: true));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      await repo.signOut();
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  group('navegación declarativa', () {
    testWidgets('/welcome navega a /register y /login con push',
        (tester) async {
      await tester.pumpWidget(build());

      router.push('/register');
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);

      router.push('/login');
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      // pop() retrocede igual que Navigator.pop.
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);
    });

    testWidgets('push + pop sobre la pestaña home conserva la pestaña',
        (tester) async {
      await tester.pumpWidget(build(signedIn: true));
      await tester.pumpAndSettle();

      router.push('/history');
      await tester.pumpAndSettle();
      expect(find.byType(HistoryScreen), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(HistoryScreen), findsNothing);
    });

    testWidgets('ruta inexistente muestra el errorBuilder', (tester) async {
      await tester.pumpWidget(build(signedIn: true));
      router.go('/ruta-que-no-existe');
      await tester.pumpAndSettle();

      expect(find.textContaining('Ruta no encontrada'), findsOneWidget);
    });
  });
}
