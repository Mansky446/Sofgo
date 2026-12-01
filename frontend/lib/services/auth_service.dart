import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:sofgo/models/login_session.dart';

class AuthException implements Exception {
  final String message;
  final bool isUnauthorized;

  const AuthException(this.message, {this.isUnauthorized = false});

  @override
  String toString() => message;
}

/// Service autentikasi yang terhubung ke endpoint /user/* pada backend Deno.
class AuthService {
  AuthService._();

  static const String baseUrl = 'http://127.0.0.1:4020';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _keyUserId = 'userId';
  static const String _keyLegacyId = 'id';
  static const String _keySessionId = 'sessionId';
  static const String _keyName = 'name';
  static const String _keyEmail = 'email';

  static Map<String, String> get _formHeaders => const {
        'Content-Type': 'application/x-www-form-urlencoded',
      };

  static Map<String, String> _authFormHeaders(String sessionId) => {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Authorization': 'Bearer $sessionId',
      };

  /// Menyimpan seluruh kredensial sesi dan profil dasar ke SecureStorage.
  static Future<void> saveSession(LoginSession session) async {
    await _storage.write(key: _keyUserId, value: session.userId);
    await _storage.write(key: _keyLegacyId, value: session.userId);
    await _storage.write(key: _keySessionId, value: session.sessionId);
    if (session.name != null && session.name!.trim().isNotEmpty) {
      await _storage.write(key: _keyName, value: session.name!.trim());
    } else {
      await _storage.delete(key: _keyName);
    }
    if (session.email != null && session.email!.trim().isNotEmpty) {
      await _storage.write(key: _keyEmail, value: session.email!.trim());
    } else {
      await _storage.delete(key: _keyEmail);
    }
  }

  /// Membaca userId & sessionId yang tersimpan (mendukung key lama 'id').
  static Future<({String userId, String sessionId})?> readStoredCredentials() async {
    final userId =
        await _storage.read(key: _keyUserId) ?? await _storage.read(key: _keyLegacyId);
    final sessionId = await _storage.read(key: _keySessionId);
    if (userId == null ||
        userId.isEmpty ||
        sessionId == null ||
        sessionId.isEmpty) {
      return null;
    }
    return (userId: userId, sessionId: sessionId);
  }

  /// Menghapus seluruh data autentikasi dari SecureStorage.
  static Future<void> clearStorage() async {
    await _storage.delete(key: _keyUserId);
    await _storage.delete(key: _keyLegacyId);
    await _storage.delete(key: _keySessionId);
    await _storage.delete(key: _keyName);
    await _storage.delete(key: _keyEmail);
  }

  /// Mendaftarkan akun baru melalui POST /user/register.
  static Future<void> register(
    String name,
    String email,
    String password,
  ) async {
    final trimmedName = name.trim();
    final body = <String, String>{
      'email': email.trim(),
      'password': password.trim(),
      if (trimmedName.isNotEmpty) 'name': trimmedName,
    };

    try {
      final res = await http.post(
        Uri.parse('$baseUrl/user/register'),
        headers: _formHeaders,
        body: body,
      );

      if (res.statusCode == 200) {
        return;
      }
      if (res.statusCode == 400) {
        if (res.body.contains('Email has been used')) {
          throw const AuthException('Email sudah terdaftar');
        }
        throw const AuthException(
          'Data tidak valid. Pastikan email benar dan password min. 8 karakter',
        );
      }
      throw const AuthException('Gagal mendaftar, coba beberapa saat lagi');
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException('Tidak dapat terhubung ke server');
    }
  }

  /// Login ke POST /user/login lalu otomatis mengambil profil via POST /user/get.
  static Future<LoginSession> login(String email, String password) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/user/login'),
        headers: _formHeaders,
        body: {
          'email': email.trim(),
          'password': password.trim(),
        },
      );

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final id = decoded['id'] as int;
        final sessionId = decoded['sessionId'] as String;

        try {
          final session = await getProfile(id.toString(), sessionId);
          await saveSession(session);
          return session;
        } on AuthException {
          final fallback = LoginSession(
            id,
            sessionId,
            email: email.trim(),
          );
          await saveSession(fallback);
          return fallback;
        }
      }

      if (res.statusCode == 400) {
        if (res.body.contains("Credential doesn't match")) {
          throw const AuthException('Email atau password salah');
        }
        throw const AuthException(
          'Format email atau password tidak valid (min. 8 karakter)',
        );
      }

      throw const AuthException('Gagal masuk ke akun');
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException('Tidak dapat terhubung ke server');
    }
  }

  /// Mengambil data profil & memvalidasi sesi aktif melalui POST /user/get.
  static Future<LoginSession> getProfile(String id, String sessionId) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/user/get'),
        headers: _authFormHeaders(sessionId),
        body: {'id': id},
      );

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final parsedId = (decoded['id'] as num?)?.toInt() ?? int.parse(id);
        final parsedName = decoded['name']?.toString();
        final parsedEmail = decoded['email']?.toString();
        return LoginSession(
          parsedId,
          sessionId,
          name: parsedName,
          email: parsedEmail,
        );
      }

      if (res.statusCode == 401) {
        throw const AuthException(
          'Sesi berakhir, silakan masuk kembali',
          isUnauthorized: true,
        );
      }

      throw const AuthException('Gagal memuat profil akun');
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException('Tidak dapat terhubung ke server');
    }
  }

  /// Logout dari POST /user/logout dan membersihkan SecureStorage.
  static Future<void> logout(String id, String sessionId) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/user/logout'),
        headers: _authFormHeaders(sessionId),
        body: {'id': id},
      );
    } catch (_) {
      // Tetap bersihkan sesi lokal meskipun server tidak terjangkau.
    } finally {
      await clearStorage();
    }
  }
}
