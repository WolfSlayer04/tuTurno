/// Cómo se vería el mismo flujo con Firebase Authentication.
///
/// No se importa `firebase_auth` a propósito: sin `google-services.json`
/// el build de Android falla. La interfaz local usa los mismos nombres
/// (`signInWithEmailAndPassword`, `createUserWithEmailAndPassword`, `signOut`)
/// para poder sustituir el cuerpo por estas llamadas.
class FirebaseLogin {
  static const steps = <String>[
    'Crear el proyecto en Firebase y descargar google-services.json.',
    'Registrar la app con el id com.tuturno.tu_turno.',
    'Activar el proveedor Correo/Contraseña en Authentication.',
    'Inicializar Firebase antes de runApp y cambiar AuthService por el SDK.',
  ];

  static const snippet = '''
await Firebase.initializeApp();

final cred = await FirebaseAuth.instance
    .signInWithEmailAndPassword(
  email: email,
  password: password,
);

final token = await cred.user?.getIdToken();
''';
}
