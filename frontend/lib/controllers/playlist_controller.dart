import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:sofgo/models/playlist.dart';
import 'package:sofgo/services/auth_service.dart';

/// Controller global untuk mengelola Playlist user dan item surah di dalamnya.
class PlaylistController extends ChangeNotifier {
  PlaylistController._internal();

  static final PlaylistController instance = PlaylistController._internal();

  List<Playlist> _playlists = [];
  final Map<int, List<int>> _itemsByPlaylistId = {};
  bool _isLoading = false;
  String? _errorMessage;

  List<Playlist> get playlists => List.unmodifiable(_playlists);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<int> itemsForPlaylist(int playlistId) {
    return List.unmodifiable(_itemsByPlaylistId[playlistId] ?? const []);
  }

  void clear() {
    _playlists = [];
    _itemsByPlaylistId.clear();
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<String?> _getToken() async {
    final creds = await AuthService.readStoredCredentials();
    return creds?.sessionId;
  }

  Future<void> fetchPlaylists() async {
    final token = await _getToken();
    if (token == null) {
      clear();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await http.get(
        Uri.parse('${AuthService.baseUrl}/playlists'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final rawList = decoded['data'] as List<dynamic>;
        _playlists = rawList
            .map((e) => Playlist.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (res.statusCode == 401) {
        _playlists = [];
      } else {
        _errorMessage = 'Gagal memuat daftar playlist';
      }
    } catch (_) {
      _errorMessage = 'Tidak dapat terhubung ke server';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> uploadCoverImage(Uint8List bytes, String filename) async {
    final token = await _getToken();
    if (token == null) {
      throw const AuthException('Silakan masuk terlebih dahulu');
    }

    final req = http.MultipartRequest(
      'POST',
      Uri.parse('${AuthService.baseUrl}/playlists/cover'),
    );
    req.headers['Authorization'] = 'Bearer $token';
    req.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
      ),
    );

    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);

    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final coverUrl = decoded['cover_url']?.toString();
      if (coverUrl != null && coverUrl.isNotEmpty) {
        return coverUrl;
      }
    }
    if (res.statusCode == 401) {
      throw const AuthException('Sesi berakhir, silakan masuk kembali');
    }
    if (res.statusCode == 400) {
      throw const AuthException(
        'Format gambar harus JPG/PNG/WEBP/GIF (maks. 5 MB)',
      );
    }
    throw const AuthException('Gagal mengunggah gambar sampul');
  }

  Future<Playlist?> createPlaylist(
    String name, {
    String? description,
    String? coverUrl,
  }) async {
    final token = await _getToken();
    if (token == null) {
      throw const AuthException('Silakan masuk terlebih dahulu');
    }

    final trimmedName = name.trim();
    final trimmedDesc = description?.trim();
    final trimmedCover = coverUrl?.trim();

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/playlists'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'name': trimmedName,
        if (trimmedDesc != null && trimmedDesc.isNotEmpty)
          'description': trimmedDesc,
        if (trimmedCover != null && trimmedCover.isNotEmpty)
          'cover_url': trimmedCover,
      }),
    );

    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final created = Playlist.fromJson(decoded['data'] as Map<String, dynamic>);
      _playlists = [created, ..._playlists];
      _itemsByPlaylistId[created.id] = [];
      notifyListeners();
      return created;
    }
    if (res.statusCode == 401) {
      throw const AuthException('Sesi berakhir, silakan masuk kembali');
    }
    throw const AuthException('Gagal membuat playlist');
  }

  Future<Playlist?> updatePlaylist(
    int playlistId,
    String name, {
    String? description,
    String? coverUrl,
  }) async {
    final token = await _getToken();
    if (token == null) {
      throw const AuthException('Silakan masuk terlebih dahulu');
    }

    final trimmedName = name.trim();
    final trimmedDesc = description?.trim();
    final trimmedCover = coverUrl?.trim();

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/playlists/$playlistId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'name': trimmedName,
        'description': (trimmedDesc != null && trimmedDesc.isNotEmpty)
            ? trimmedDesc
            : null,
        'cover_url': (trimmedCover != null && trimmedCover.isNotEmpty)
            ? trimmedCover
            : null,
      }),
    );

    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final updated = Playlist.fromJson(decoded['data'] as Map<String, dynamic>);
      final idx = _playlists.indexWhere((p) => p.id == playlistId);
      if (idx != -1) {
        _playlists[idx] = updated;
      }
      notifyListeners();
      return updated;
    }
    if (res.statusCode == 401) {
      throw const AuthException('Sesi berakhir, silakan masuk kembali');
    }
    throw const AuthException('Gagal memperbarui playlist');
  }

  Future<bool> deletePlaylist(int playlistId) async {
    final token = await _getToken();
    if (token == null) {
      return false;
    }

    try {
      final res = await http.delete(
        Uri.parse('${AuthService.baseUrl}/playlists/$playlistId'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      if (res.statusCode == 200) {
        _playlists = _playlists.where((p) => p.id != playlistId).toList();
        _itemsByPlaylistId.remove(playlistId);
        notifyListeners();
        return true;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  Future<List<int>> fetchPlaylistItems(int playlistId) async {
    final token = await _getToken();
    if (token == null) {
      return const [];
    }

    try {
      final res = await http.get(
        Uri.parse('${AuthService.baseUrl}/playlists/$playlistId/items'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final rawList = decoded['data'] as List<dynamic>;
        final surahIds = rawList
            .map((e) => ((e as Map<String, dynamic>)['surah_id'] as num).toInt())
            .toList();
        _itemsByPlaylistId[playlistId] = surahIds;
        _updatePlaylistCount(playlistId, surahIds.length);
        notifyListeners();
        return surahIds;
      }
    } catch (_) {
      // Abaikan error sementara
    }
    return itemsForPlaylist(playlistId);
  }

  Future<bool> addSurahToPlaylist(int playlistId, int surahId) async {
    final token = await _getToken();
    if (token == null) {
      throw const AuthException('Silakan masuk terlebih dahulu');
    }

    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/playlists/$playlistId/items'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'surah_id': surahId}),
    );

    if (res.statusCode == 200) {
      final current = List<int>.from(_itemsByPlaylistId[playlistId] ?? []);
      if (!current.contains(surahId)) {
        current.add(surahId);
        _itemsByPlaylistId[playlistId] = current;
        final idx = _playlists.indexWhere((p) => p.id == playlistId);
        if (idx != -1) {
          _playlists[idx] = _playlists[idx].copyWith(
            itemCount: _playlists[idx].itemCount + 1,
          );
        }
      }
      notifyListeners();
      return true;
    }
    if (res.statusCode == 401) {
      throw const AuthException('Sesi berakhir, silakan masuk kembali');
    }
    return false;
  }

  Future<bool> removeSurahFromPlaylist(int playlistId, int surahId) async {
    final token = await _getToken();
    if (token == null) {
      return false;
    }

    try {
      final res = await http.delete(
        Uri.parse(
          '${AuthService.baseUrl}/playlists/$playlistId/items/$surahId',
        ),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      if (res.statusCode == 200) {
        final current = List<int>.from(_itemsByPlaylistId[playlistId] ?? []);
        final removed = current.remove(surahId);
        _itemsByPlaylistId[playlistId] = current;
        if (removed) {
          final idx = _playlists.indexWhere((p) => p.id == playlistId);
          if (idx != -1) {
            final nextCount =
                (_playlists[idx].itemCount - 1).clamp(0, 999999);
            _playlists[idx] = _playlists[idx].copyWith(itemCount: nextCount);
          }
        }
        notifyListeners();
        return true;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  void _updatePlaylistCount(int playlistId, int count) {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx != -1) {
      _playlists[idx] = _playlists[idx].copyWith(itemCount: count);
    }
  }
}
