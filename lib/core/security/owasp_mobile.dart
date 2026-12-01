/// Controles de Tu Turno frente al OWASP Mobile Top 10 (2024).
class OwaspControl {
  final String id;
  final String title;
  final String how;

  const OwaspControl(this.id, this.title, this.how);
}

const owaspMobileTop10 = <OwaspControl>[
  OwaspControl(
    'M1',
    'Uso indebido de credenciales',
    'No hay claves en el código. La sesión guarda un token aleatorio, no la contraseña.',
  ),
  OwaspControl(
    'M2',
    'Cadena de suministro',
    'Dependencias fijadas en pubspec.yaml. No se descarga código en tiempo de ejecución.',
  ),
  OwaspControl(
    'M3',
    'Autenticación insegura',
    'Política de contraseña, mismo mensaje si el correo o la clave fallan, y tope de intentos.',
  ),
  OwaspControl(
    'M4',
    'Validación de entrada',
    'Correo, nombre y perfil de ruta se revisan antes de usarse. El perfil OSRM está en una lista.',
  ),
  OwaspControl(
    'M5',
    'Comunicación insegura',
    'ApiClient solo acepta HTTPS. Android bloquea HTTP claro.',
  ),
  OwaspControl(
    'M6',
    'Privacidad',
    'La cuenta vive en el dispositivo. No se envían correo ni contraseña a un servidor propio.',
  ),
  OwaspControl(
    'M7',
    'Protección del binario',
    'Release ofuscable con --obfuscate. El secreto no está en el APK: la clave no se guarda en claro.',
  ),
  OwaspControl(
    'M8',
    'Mala configuración',
    'allowBackup en falso, tráfico claro prohibido y banner de debug oculto.',
  ),
  OwaspControl(
    'M9',
    'Almacenamiento inseguro',
    'Hive guarda sal y hash. Cerrar sesión borra el token. La contraseña nunca se escribe.',
  ),
  OwaspControl(
    'M10',
    'Criptografía insuficiente',
    'Sal por cuenta y 4000 rondas de SHA-256. Firebase Auth, en producción, usa scrypt.',
  ),
];
