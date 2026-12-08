import 'package:flutter_test/flutter_test.dart';
import 'package:tu_turno/main.dart';

import 'fakes/fake_auth_repository.dart';

void main() {
  testWidgets('Welcome screen shows brand', (tester) async {
    await tester.pumpWidget(
      TuTurnoApp(authRepository: FakeAuthRepository()),
    );
    await tester.pump();
    expect(find.text('Tu Turno'), findsOneWidget);
    expect(find.text('Comenzar'), findsOneWidget);
  });
}
