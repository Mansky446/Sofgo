/// Model sesi autentikasi user dengan data profil dan fallback tampilan.
class LoginSession {
  int id;
  String sessionId;
  String? name;
  String? email;
  String? avatarUrl;

  LoginSession(
    this.id,
    this.sessionId, {
    this.name,
    this.email,
    this.avatarUrl,
  });

  String get userId => id.toString();

  /// Nama tampilan user: prioritas name, lalu email, lalu fallback default.
  String get displayName {
    final trimmedName = name?.trim();
    if (trimmedName != null && trimmedName.isNotEmpty) {
      return trimmedName;
    }
    final trimmedEmail = email?.trim();
    if (trimmedEmail != null && trimmedEmail.isNotEmpty) {
      return trimmedEmail;
    }
    return 'Sahabat Sofgo';
  }

  /// Seed untuk inisial UserAvatar: gunakan name atau email jika name null.
  String get avatarSeedName {
    final trimmedName = name?.trim();
    if (trimmedName != null && trimmedName.isNotEmpty) {
      return trimmedName;
    }
    final trimmedEmail = email?.trim();
    if (trimmedEmail != null && trimmedEmail.isNotEmpty) {
      return trimmedEmail;
    }
    return 'Sahabat Sofgo';
  }
}
