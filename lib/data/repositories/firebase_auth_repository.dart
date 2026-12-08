import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';

import '../../models/app_user.dart';
import 'auth_repository.dart';

/// Implementación real de [AuthRepository] sobre **Firebase Authentication**
/// (correo/contraseña y Google) con perfil persistido en **Cloud Firestore**.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    fb.FirebaseAuth? auth,
    FirebaseFirestore? database,
    GoogleSignIn? googleSignIn,
  })  : _auth = auth ?? fb.FirebaseAuth.instance,
        _db = database ?? FirebaseFirestore.instance,
        _google = googleSignIn ?? GoogleSignIn.instance;

  final fb.FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final GoogleSignIn _google;

  static const List<String> _googleScopes = ['email', 'profile'];

  bool _googleInitialized = false;

  // ---------------------------------------------------------------- Auth --

  @override
  Stream<AppUser?> authStateChanges() =>
      _auth.authStateChanges().map(_mapUser);

  @override
  AppUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = _mapUser(credential.user)!;
    await _saveProfile(user);
    return user;
  }

  @override
  Future<AppUser> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(fullName.trim());
    final user = _mapUser(credential.user)!.copyWith(displayName: fullName.trim());
    await _saveProfile(user);
    return user;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    await _ensureGoogleInitialized();
    final account = await _google.authenticate();

    final authorization =
        await account.authorizationClient.authorizationForScopes(_googleScopes) ??
            await account.authorizationClient.authorizeScopes(_googleScopes);

    final credential = fb.GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
      accessToken: authorization.accessToken,
    );

    final result = await _auth.signInWithCredential(credential);
    final user = _mapUser(result.user)!;
    await _saveProfile(user);
    return user;
  }

  @override
  Future<void> sendPasswordReset({required String email}) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  @override
  Future<void> signOut() async {
    try {
      await _google.signOut();
    } catch (_) {
      // Sin sesión de Google no hay nada que cerrar.
    }
    await _auth.signOut();
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await _google.initialize();
    _googleInitialized = true;
  }

  // -------------------------------------------------------------- Firestore --

  AppUser? _mapUser(fb.User? user) => user == null
      ? null
      : AppUser(
          uid: user.uid,
          email: user.email ?? '',
          displayName: (user.displayName ?? '').isEmpty
              ? (user.email ?? '').split('@').first
              : user.displayName!,
          photoUrl: user.photoURL,
        );

  /// Crea/actualiza `users/{uid}` en Firestore.
  ///
  /// Nunca lanza: si Firestore aún no está disponible (sin red, base de datos
  /// sin crear o reglas que lo impiden) el inicio de sesión no debe fallar.
  /// Los campos nulos se omiten para no borrar datos ya editados (teléfono,
  /// foto, colonia) en los inicios de sesión posteriores.
  Future<void> _saveProfile(AppUser user) async {
    try {
      final ref = _db.collection('users').doc(user.uid);
      final data = <String, Object?>{
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName,
        if (user.photoUrl != null) 'photoUrl': user.photoUrl,
        if (user.phone != null) 'phone': user.phone,
        if (user.location != null) 'location': user.location,
        if (user.createdAt != null)
          'createdAt': user.createdAt!.toIso8601String(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      };

      // `createdAt` solo la primera vez: en los siguientes accesos se
      // conserva la fecha real de registro guardada en la base de datos.
      try {
        final existing = await ref.get();
        if (existing.exists) data.remove('createdAt');
      } catch (_) {
        // Sin red: se omite el ajuste de createdAt.
      }

      await ref.set(data, SetOptions(merge: true));
    } catch (_) {
      // Se reintenta en el próximo inicio de sesión.
    }
  }

  // ------------------------------------------------------------- Perfil --

  @override
  Stream<AppUser?> watchProfile(String uid) => _db
          .collection('users')
          .doc(uid)
          .snapshots()
          .map((doc) {
        final data = doc.data();
        if (!doc.exists || data == null) return null;

        // Correo y uid siempre vienen de Firebase Auth; el resto del
        // documento guardado (con respaldo a Auth si el campo está vacío).
        final authUser = _mapUser(_auth.currentUser);
        return AppUser(
          uid: uid,
          email: authUser?.email ?? '${data['email'] ?? ''}',
          displayName: _text(data['displayName']) ??
              authUser?.displayName ??
              '',
          photoUrl: _text(data['photoUrl']) ?? authUser?.photoUrl,
          phone: _text(data['phone']),
          location: _text(data['location']),
          createdAt: _date(data['createdAt']),
        );
      });

  @override
  Future<void> updateProfile(AppUser user) async {
    // 1) Perfil en Firestore (solo los campos editables).
    await _db.collection('users').doc(user.uid).set(
      {
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName,
        'photoUrl': user.photoUrl,
        'phone': user.phone,
        'location': user.location,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    // 2) Se refleja también en Firebase Auth, para que el saludo del inicio
    //    y la sesión de otros equipos muestren los mismos datos.
    final fbUser = _auth.currentUser;
    if (fbUser != null) {
      if (fbUser.displayName != user.displayName) {
        await fbUser.updateDisplayName(user.displayName);
      }
      if (fbUser.photoURL != user.photoUrl) {
        await fbUser.updatePhotoURL(user.photoUrl);
      }
    }
  }

  /// Convierte un valor de texto tolerando `null` y strings vacíos.
  static String? _text(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  /// Acepta ISO-8601 (String) y `Timestamp` (serverTimestamp de Firestore).
  static DateTime? _date(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    return DateTime.tryParse(value.toString());
  }
}
