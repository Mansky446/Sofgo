import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sofgo/models/surah_prev.dart';

enum ArabicFontStyleOption {
  systemDefault('Default'),
  serif('Serif'),
  sans('Sans');

  final String label;
  const ArabicFontStyleOption(this.label);

  static ArabicFontStyleOption fromKey(String? value) {
    for (final item in values) {
      if (item.name == value) {
        return item;
      }
    }
    return ArabicFontStyleOption.systemDefault;
  }
}

/// Controller global untuk preferensi lokal (Terakhir Dibaca & Font Arab).
class PreferencesController extends ChangeNotifier {
  PreferencesController._internal();

  static final PreferencesController instance =
      PreferencesController._internal();

  static const String _keyFontSize = 'arabic_font_size';
  static const String _keyFontFamily = 'arabic_font_family';

  static const String _keyLastSurahId = 'last_read_surah_id';
  static const String _keyLastSurahNo = 'last_read_surah_no';
  static const String _keyLastSurahName = 'last_read_surah_name';
  static const String _keyLastArabName = 'last_read_arab_name';
  static const String _keyLastAyatCount = 'last_read_ayat_count';
  static const String _keyLastFrom = 'last_read_from';
  static const String _keyLastMeaning = 'last_read_meaning';
  static const String _keyLastTimestamp = 'last_read_timestamp';

  double _arabicFontSize = 26.0;
  ArabicFontStyleOption _arabicFontStyle = ArabicFontStyleOption.systemDefault;
  SurahPrev? _lastReadSurah;
  DateTime? _lastReadAt;
  bool _loaded = false;

  double get arabicFontSize => _arabicFontSize;
  ArabicFontStyleOption get arabicFontStyle => _arabicFontStyle;
  SurahPrev? get lastReadSurah => _lastReadSurah;
  DateTime? get lastReadAt => _lastReadAt;

  String? get resolvedArabicFontFamily {
    switch (_arabicFontStyle) {
      case ArabicFontStyleOption.systemDefault:
        return null;
      case ArabicFontStyleOption.serif:
        return 'serif';
      case ArabicFontStyleOption.sans:
        return 'sans-serif';
    }
  }

  String get lastReadTimeLabel {
    final dt = _lastReadAt;
    if (dt == null) {
      return '';
    }
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) {
      return 'Baru saja';
    }
    if (diff.inHours < 1) {
      return '${diff.inMinutes} mnt lalu';
    }
    if (diff.inDays < 1) {
      return '${diff.inHours} jam lalu';
    }
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  Future<void> load() async {
    if (_loaded) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();

    final savedSize = prefs.getDouble(_keyFontSize);
    if (savedSize != null) {
      _arabicFontSize = savedSize.clamp(20.0, 36.0);
    }

    _arabicFontStyle =
        ArabicFontStyleOption.fromKey(prefs.getString(_keyFontFamily));

    final lastId = prefs.getInt(_keyLastSurahId);
    final lastNo = prefs.getInt(_keyLastSurahNo);
    final lastName = prefs.getString(_keyLastSurahName);
    final lastArabName = prefs.getString(_keyLastArabName);
    final lastAyatCount = prefs.getInt(_keyLastAyatCount);
    final lastTs = prefs.getInt(_keyLastTimestamp);

    if (lastId != null &&
        lastNo != null &&
        lastName != null &&
        lastArabName != null &&
        lastAyatCount != null) {
      _lastReadSurah = SurahPrev(
        lastId,
        lastNo,
        lastName,
        lastArabName,
        lastAyatCount,
        from: prefs.getString(_keyLastFrom),
        meaning: prefs.getString(_keyLastMeaning),
      );
      if (lastTs != null) {
        _lastReadAt = DateTime.fromMillisecondsSinceEpoch(lastTs);
      }
    }

    _loaded = true;
    notifyListeners();
  }

  Future<void> setArabicFontSize(double size) async {
    final clamped = size.clamp(20.0, 36.0);
    _arabicFontSize = clamped;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyFontSize, clamped);
  }

  Future<void> setArabicFontStyle(ArabicFontStyleOption style) async {
    _arabicFontStyle = style;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFontFamily, style.name);
  }

  Future<void> saveLastRead(SurahPrev surah) async {
    final now = DateTime.now();
    _lastReadSurah = surah;
    _lastReadAt = now;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyLastSurahId, surah.id);
    await prefs.setInt(_keyLastSurahNo, surah.no);
    await prefs.setString(_keyLastSurahName, surah.name);
    await prefs.setString(_keyLastArabName, surah.arabName);
    await prefs.setInt(_keyLastAyatCount, surah.ayatCount);
    if (surah.from != null) {
      await prefs.setString(_keyLastFrom, surah.from!);
    } else {
      await prefs.remove(_keyLastFrom);
    }
    if (surah.meaning != null) {
      await prefs.setString(_keyLastMeaning, surah.meaning!);
    } else {
      await prefs.remove(_keyLastMeaning);
    }
    await prefs.setInt(_keyLastTimestamp, now.millisecondsSinceEpoch);
  }
}
