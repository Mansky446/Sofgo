import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart';
import 'package:sofgo/models/surah_prev.dart';

/// Controller global untuk daftar 114 surah agar dibagikan antara Home dan Search.
class SurahController extends ChangeNotifier {
  SurahController._internal();

  static final SurahController instance = SurahController._internal();

  List<SurahPrev?> _surahs = [];
  int _surahCount = 0;
  int _fetchedCount = 0;
  bool _hasError = false;
  bool _isFetching = false;

  List<SurahPrev?> get surahs => _surahs;
  int get surahCount => _surahCount;
  int get fetchedCount => _fetchedCount;
  bool get hasError => _hasError;
  bool get isFetching => _isFetching;
  bool get isFullyLoaded => _surahCount > 0 && _fetchedCount >= _surahCount;

  List<SurahPrev> get loadedSurahs => _surahs.whereType<SurahPrev>().toList();

  Future<void> ensureLoaded() async {
    if (isFullyLoaded || _isFetching) {
      return;
    }
    if (_surahCount > 0 && _fetchedCount < _surahCount) {
      _isFetching = true;
      try {
        await _fetchNextData();
      } finally {
        _isFetching = false;
      }
      return;
    }
    await fetchInitData();
  }

  Future<void> fetchInitData() async {
    if (_isFetching) {
      return;
    }
    _isFetching = true;
    _hasError = false;
    notifyListeners();

    try {
      final url = Uri.parse("http://127.0.0.1:4020/init-surah");
      final res = await get(url);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;

        _surahCount = (data["surahCount"] as num).toInt();
        _fetchedCount = (data["fetchedCount"] as num).toInt();
        _surahs = List.filled(_surahCount, null);

        for (final rawSurah in (data["data"] as List<dynamic>)) {
          final parsed = SurahPrev.fromJson(rawSurah as Map<String, dynamic>);
          _surahs[parsed.id] = parsed;
        }
        notifyListeners();
        if (_fetchedCount < _surahCount) {
          await _fetchNextData();
        }
      } else {
        _hasError = true;
        notifyListeners();
      }
    } catch (_) {
      _hasError = true;
      notifyListeners();
    } finally {
      _isFetching = false;
    }
  }

  Future<void> _fetchNextData() async {
    try {
      final url = Uri.parse("http://127.0.0.1:4020/surah?from=$_fetchedCount");
      final res = await get(url);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final nextFetchedCount = (data["fetchedCount"] as num).toInt();

        for (final rawSurah in (data["data"] as List<dynamic>)) {
          final parsed = SurahPrev.fromJson(rawSurah as Map<String, dynamic>);
          _surahs[parsed.id] = parsed;
        }

        _fetchedCount += nextFetchedCount;
        notifyListeners();

        if (nextFetchedCount > 0 && _fetchedCount < _surahCount) {
          await _fetchNextData();
        }
      }
    } catch (_) {
      notifyListeners();
    }
  }
}
