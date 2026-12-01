import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:sofgo/models/saved_ayat.dart';
import 'package:sofgo/services/auth_service.dart';

/// Controller global untuk mengelola Ayat Disimpan (Bookmark) user.
class SavedAyatController extends ChangeNotifier {
  SavedAyatController._internal();

  static final SavedAyatController instance = SavedAyatController._internal();

  List<SavedAyat> _savedAyats = [];
  bool _isLoading = false;

  List<SavedAyat> get savedAyats => List.unmodifiable(_savedAyats);
  bool get isLoading => _isLoading;
  int get count => _savedAyats.length;

  bool isSaved(int surahId, int ayatNumber) {
    return _savedAyats.any(
      (item) => item.surahId == surahId && item.ayatNumber == ayatNumber,
    );
  }

  void clear() {
    _savedAyats = [];
    _isLoading = false;
    notifyListeners();
  }

  Future<String?> _getToken() async {
    final creds = await AuthService.readStoredCredentials();
    return creds?.sessionId;
  }

  Future<void> fetchSavedAyats() async {
    final token = await _getToken();
    if (token == null) {
      clear();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final res = await http.get(
        Uri.parse('${AuthService.baseUrl}/saved-ayats'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final rawList = decoded['data'] as List<dynamic>;
        _savedAyats = rawList
            .map((e) => SavedAyat.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (res.statusCode == 401) {
        _savedAyats = [];
      }
    } catch (_) {
      // Abaikan error jaringan sementara
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Toggle simpan/hapus ayat. Mengembalikan true jika tersimpan, false jika dihapus.
  Future<bool> toggleSaveAyat(int surahId, int ayatNumber) async {
    final token = await _getToken();
    if (token == null) {
      throw const AuthException('Silakan masuk terlebih dahulu');
    }

    final currentlySaved = isSaved(surahId, ayatNumber);
    if (currentlySaved) {
      final removed = await removeSavedAyat(surahId, ayatNumber);
      if (!removed) {
        throw const AuthException('Gagal menghapus penanda ayat');
      }
      return false;
    }

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/saved-ayats'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'surah_id': surahId,
        'ayat_number': ayatNumber,
      }),
    );

    if (res.statusCode == 200) {
      if (!isSaved(surahId, ayatNumber)) {
        _savedAyats = [
          SavedAyat(
            id: 0,
            surahId: surahId,
            ayatNumber: ayatNumber,
            createdAt: DateTime.now(),
          ),
          ..._savedAyats,
        ];
        notifyListeners();
      }
      return true;
    }
    if (res.statusCode == 401) {
      throw const AuthException('Sesi berakhir, silakan masuk kembali');
    }
    throw const AuthException('Gagal menyimpan ayat');
  }

  Future<bool> removeSavedAyat(int surahId, int ayatNumber) async {
    final token = await _getToken();
    if (token == null) {
      return false;
    }

    try {
      final res = await http.delete(
        Uri.parse(
          '${AuthService.baseUrl}/saved-ayats/$surahId/$ayatNumber',
        ),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      if (res.statusCode == 200) {
        _savedAyats = _savedAyats
            .where(
              (item) =>
                  !(item.surahId == surahId && item.ayatNumber == ayatNumber),
            )
            .toList();
        notifyListeners();
        return true;
      }
    } catch (_) {
      return false;
    }
    return false;
  }
}
