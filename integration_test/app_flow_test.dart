// Prueba de integración de Tu Turno (punto 6 de la rúbrica).
//
// Monta la app real (router + providers + pantallas) con un repositorio de
// autenticación en memoria, de modo que el flujo completo se ejecuta sin
// tocar Firebase ni pedir permisos.
//
// Ejecutar en un dispositivo/emulador:
//   flutter test integration_test/app_flow_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tu_turno/main.dart';
import 'package:tu_turno/screens/home_screen.dart';

import '../test/fakes/fake_auth_repository.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('flujo completo: bienvenida → registro → inicio',
      (tester) async {
    final auth = FakeAuthRepository();
    await tester.pumpWidget(TuTurnoApp(authRepository: auth));
    await tester.pump(const Duration(milliseconds: 300));

    // 1) Pantalla de bienvenida con la marca.
    expect(find.text('Tu Turno'), findsOneWidget);
    expect(find.text('Comenzar'), findsOneWidget);

    // 2) Navegación declarativa al registro.
    await tester.tap(find.text('Comenzar'));
    await tester.pumpAndSettle();
    expect(find.text('Crea tu cuenta'), findsOneWidget);

    // 3) Formulario con validación real.
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ana López');
    await tester.enterText(fields.at(1), 'ana@ejemplo.com');
    await tester.enterText(fields.at(2), 'TuTurno2026');
    await tester.enterText(fields.at(3), 'TuTurno2026');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    // 4) Alta de la cuenta: el guard de sesión lleva al inicio.
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(auth.currentUser?.email, 'ana@ejemplo.com');
  });
}
