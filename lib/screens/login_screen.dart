import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../core/utils/validators.dart';
import '../state/app_state.dart';
import '../state/auth_viewmodel.dart';
import '../theme/app_colors.dart';
import '../widgets/app_logo.dart';
import '../widgets/primary_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openHome() {
    context.read<AppState>().setBottomIndex(0);
    // Navegación declarativa: el guard del router validará la sesión; si la
    // sesión ya está disponible se entra directo al shell de pestañas.
    if (context.read<AuthViewModel>().isAuthenticated) {
      context.go('/home');
    }
  }

  Future<void> _login() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final auth = context.read<AuthViewModel>();
    final ok = await auth.signInWithEmail(
      email: _email.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (!ok) {
      _showError(auth.errorMessage ?? 'No se pudo iniciar sesión');
      return;
    }
    _openHome();
  }

  Future<void> _loginWithGoogle() async {
    final auth = context.read<AuthViewModel>();
    final ok = await auth.signInWithGoogle();
    if (!mounted) return;
    if (!ok) {
      _showError(auth.errorMessage ?? 'No se pudo iniciar sesión con Google');
      return;
    }
    _openHome();
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();
    if (Validators.email(email) != null) {
      _showError('Escribe un correo válido para recuperar tu contraseña');
      return;
    }
    final auth = context.read<AuthViewModel>();
    final ok = await auth.sendPasswordReset(email: email);
    if (!mounted) return;
    _showError(
      ok
          ? 'Te enviamos un correo para restablecer tu contraseña'
          : auth.errorMessage ?? 'No se pudo enviar el correo',
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            context.canPop() ? context.pop() : context.go('/welcome');
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Column(
                    children: [
                      const AppLogo(size: 76),
                      const SizedBox(height: 12),
                      Text(
                        'Tu Turno',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  '¡Qué bueno tenerte de vuelta!',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Inicia sesión con tu correo y contraseña',
                  style: GoogleFonts.inter(color: AppColors.muted),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    hintText: 'tu@correo.com',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.password],
                  validator: Validators.required,
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: auth.isLoading ? null : _forgotPassword,
                    child: const Text('¿Olvidaste tu contraseña?'),
                  ),
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  label: 'Iniciar sesión',
                  loading: auth.isLoading,
                  onPressed: _login,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'o continúa con',
                        style: GoogleFonts.inter(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 18),
                SecondaryButton(
                  label: 'Continuar con Google',
                  onPressed: _loginWithGoogle,
                ),
                const SizedBox(height: 24),
                Center(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '¿No tienes cuenta? ',
                        style: GoogleFonts.inter(color: AppColors.muted),
                      ),
                      TextButton(
                        onPressed: () => context.pushReplacement('/register'),
                        child: const Text('Regístrate'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
