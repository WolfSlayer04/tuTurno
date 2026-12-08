import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../core/utils/validators.dart';
import '../models/app_user.dart';
import '../state/auth_viewmodel.dart';
import '../theme/app_colors.dart';
import '../widgets/primary_button.dart';

/// Edición del perfil de usuario.
///
/// Los datos se guardan en **Cloud Firestore** (`users/{uid}`) a través de
/// `AuthViewModel.updateProfile`, por lo que quedan disponibles en todos los
/// dispositivos con la misma cuenta y se reflejan en tiempo real en la
/// pantalla de Perfil.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _location;
  late final TextEditingController _photo;

  @override
  void initState() {
    super.initState();
    // Se precargan los valores actuales de la base de datos.
    final profile = context.read<AuthViewModel>().profile;
    _name = TextEditingController(text: profile?.displayName ?? '');
    _phone = TextEditingController(text: profile?.phone ?? '');
    _location = TextEditingController(text: profile?.location ?? '');
    _photo = TextEditingController(text: profile?.photoUrl ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _location.dispose();
    _photo.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final auth = context.read<AuthViewModel>();
    final current = auth.user;
    if (current == null) return;

    final updates = AppUser(
      uid: current.uid,
      email: current.email,
      displayName: _name.text.trim(),
      phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      location: _location.text.trim().isEmpty ? null : _location.text.trim(),
      photoUrl: _photo.text.trim().isEmpty ? null : _photo.text.trim(),
      createdAt: auth.profile?.createdAt ?? current.createdAt,
    );

    final ok = await auth.updateProfile(updates);
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'No se pudo guardar el perfil'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Perfil actualizado')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final profile = auth.profile;

    return Scaffold(
      backgroundColor: AppColors.lightGray,
      appBar: AppBar(
        backgroundColor: AppColors.lightGray,
        elevation: 0,
        foregroundColor: AppColors.primary,
        title: Text(
          'Editar perfil',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            // ---------------------------------------------------- avatar --
            Center(
              child: _AvatarPreview(url: _photo.text),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                profile?.email ?? '',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: AppColors.muted,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ----------------------------------------------------- form --
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FieldLabel('Nombre completo'),
                  TextFormField(
                    controller: _name,
                    initialValue: null,
                    textCapitalization: TextCapitalization.words,
                    validator: Validators.fullName,
                    decoration: _inputDecoration('Ej. Ana López Pérez'),
                  ),
                  const SizedBox(height: 16),
                  _FieldLabel('Teléfono'),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    validator: Validators.phone,
                    decoration: _inputDecoration('Ej. 999 123 4567'),
                  ),
                  const SizedBox(height: 16),
                  _FieldLabel('Colonia o ciudad'),
                  TextFormField(
                    controller: _location,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (v) => Validators.required(
                      v,
                      'Indica tu colonia o ciudad',
                    ),
                    decoration: _inputDecoration('Ej. Centro, Mérida'),
                  ),
                  const SizedBox(height: 16),
                  _FieldLabel('Foto de perfil (URL)'),
                  TextFormField(
                    controller: _photo,
                    keyboardType: TextInputType.url,
                    validator: Validators.photoUrl,
                    onChanged: (_) => setState(() {}),
                    decoration: _inputDecoration('https://…'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Guardar cambios',
              loading: auth.isLoading,
              onPressed: auth.isLoading ? null : _save,
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: 'Cancelar',
              onPressed: () => context.pop(),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: GoogleFonts.inter(color: AppColors.muted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE4E7EC)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE4E7EC)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.turquoise, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.6),
        ),
      );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.darkGray,
          ),
        ),
      );
}

class _AvatarPreview extends StatelessWidget {
  const _AvatarPreview({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 40,
      backgroundColor: AppColors.mint,
      foregroundImage: url.isEmpty ? null : NetworkImage(url),
      onForegroundImageError: url.isEmpty ? null : (_, __) {},
      child: const Icon(
        Icons.person_outline_rounded,
        size: 36,
        color: AppColors.turquoise,
      ),
    );
  }
}
