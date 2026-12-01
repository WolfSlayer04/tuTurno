import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app_routes.dart';
import 'app/app_scope.dart';
import 'data/local/local_database.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalDatabase.instance.open();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const TuTurnoApp());
}

class TuTurnoApp extends StatelessWidget {
  const TuTurnoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      child: MaterialApp(
        title: 'Tu Turno',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.welcome,
        onGenerateRoute: AppRoutes.onGenerate,
        color: AppColors.primary,
      ),
    );
  }
}
