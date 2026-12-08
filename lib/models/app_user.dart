/// Usuario autenticado de la app.
///
/// Se construye desde Firebase Auth y se persiste en Firestore en la
/// colección `users/{uid}`. El modelo es puro (sin dependencias de Firebase)
/// para poder probarlo con datos locales.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.phone,
    this.location,
    this.createdAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;

  /// Teléfono de contacto (opcional, se edita desde Perfil).
  final String? phone;

  /// Colonia / ciudad guardada en el perfil (la GPS tiene prioridad en UI).
  final String? location;
  final DateTime? createdAt;

  /// Nombre de pila, usado para el saludo del inicio.
  String get firstName {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return email.split('@').first;
    return trimmed.split(' ').first;
  }

  /// Iniciales para el avatar del perfil (máximo 2 letras).
  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        uid: json['uid'] as String? ?? '',
        email: json['email'] as String? ?? '',
        displayName: json['displayName'] as String? ?? '',
        photoUrl: json['photoUrl'] as String?,
        phone: json['phone'] as String?,
        location: json['location'] as String?,
        createdAt: json['createdAt'] == null
            ? null
            : DateTime.tryParse(json['createdAt'].toString()),
      );

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'photoUrl': photoUrl,
        'phone': phone,
        'location': location,
        'createdAt': createdAt?.toIso8601String(),
      };

  AppUser copyWith({
    String? displayName,
    String? photoUrl,
    String? phone,
    String? location,
    DateTime? createdAt,
  }) =>
      AppUser(
        uid: uid,
        email: email,
        displayName: displayName ?? this.displayName,
        photoUrl: photoUrl ?? this.photoUrl,
        phone: phone ?? this.phone,
        location: location ?? this.location,
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  bool operator ==(Object other) => other is AppUser && other.uid == uid;

  @override
  int get hashCode => uid.hashCode;

  @override
  String toString() => 'AppUser(uid: $uid, email: $email)';
}
