import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Logo oficial de Tu Turno (`assets/img/logo.png`).
///
/// Es la misma imagen que se usa como icono de la aplicación en el
/// escritorio del teléfono, de modo que la marca es idéntica dentro y
/// fuera de la app.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 88,
    this.radius,
  });

  /// Lado del logo en píxeles lógicos.
  final double size;

  /// Radio de esquinas. Si es `null` se respeta la forma de la imagen.
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/img/logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      // Si el asset falta, la pantalla sigue funcionando.
      errorBuilder: (_, __, ___) => Container(
        width: size,
        height: size,
        color: AppColors.mint,
        alignment: Alignment.center,
        child: Icon(
          Icons.restaurant_rounded,
          size: size * 0.4,
          color: AppColors.primary,
        ),
      ),
    );

    if (radius == null) return image;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius!),
      child: image,
    );
  }
}
