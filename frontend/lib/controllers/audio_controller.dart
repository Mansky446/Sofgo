import 'dart:collection';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart';
import 'package:sofgo/models/ayat.dart';
import 'package:sofgo/models/surah_prev.dart';

class _AyatStreamData {
  final Ayat data;
  Uint8List? audioBuffer;
  Future<void>? future;

  _AyatStreamData(this.data);
}

enum AudioStreamState {
  play,
  pause,
  pauseCompleted,
  stop,
}

/// Controller audio global berbasis ChangeNotifier agar murottal tetap berjalan lintas halaman.
class AudioController extends ChangeNotifier {
  AudioController._internal() {
    _initPlayer();
  }

  static final AudioController instance = AudioController._internal();

  final AudioPlayer _player = AudioPlayer();
  final Queue<_AyatStreamData> _prevs = Queue();
  final Queue<_AyatStreamData> _nexts = Queue();

  _AyatStreamData? _current;
  SurahPrev? _currentSurah;
  List<Ayat?> _currentAyats = [];
  final List<SurahPrev> _recentSurahs = [];

  Duration _currentDuration = Duration.zero;
  Duration _currentPosition = Duration.zero;
  AudioStreamState _state = AudioStreamState.stop;
  bool _isLoading = false;
  int _playRequestId = 0;

  SurahPrev? get currentSurah => _currentSurah;
  Ayat? get currentAyat => _current?.data;
  bool get hasTrack => _current != null && _currentSurah != null;
  bool get isPlaying => _state == AudioStreamState.play;
  bool get isPaused => _state == AudioStreamState.pause;
  bool get isLoading => _isLoading;
  AudioStreamState get streamState => _state;
  Duration get duration => _currentDuration;
  Duration get position => _currentPosition;
  List<SurahPrev> get recentSurahs => List.unmodifiable(_recentSurahs);

  double get progress {
    final totalMs = _currentDuration.inMilliseconds;
    if (totalMs <= 0) {
      return 0.0;
    }
    return (_currentPosition.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  bool get hasPrev {
    if (!hasTrack) {
      return false;
    }
    return _current!.data.no > 1;
  }

  bool get hasNext {
    if (!hasTrack) {
      return false;
    }
    return _current!.data.no < _currentSurah!.ayatCount;
  }

  void _initPlayer() {
    _player.setReleaseMode(ReleaseMode.release);

    _player.onDurationChanged.listen((duration) {
      _currentDuration = duration;
      notifyListeners();
    });

    _player.onPositionChanged.listen((position) {
      _currentPosition = position;
      notifyListeners();
    });

    _player.onPlayerStateChanged.listen((state) {
      switch (state) {
        case PlayerState.playing:
          _state = AudioStreamState.play;
          _isLoading = false;
          notifyListeners();
          break;
        case PlayerState.paused:
          _state = AudioStreamState.pause;
          notifyListeners();
          break;
        case PlayerState.completed:
          _state = AudioStreamState.pauseCompleted;
          _currentPosition = Duration.zero;
          notifyListeners();
          if (hasNext) {
            startNextAudio();
          }
          break;
        case PlayerState.stopped:
          _state = AudioStreamState.stop;
          notifyListeners();
          break;
        case PlayerState.disposed:
          break;
      }
    });
  }

  /// Memperbarui daftar ayat yang sudah dimuat agar pre-fetch tetap berjalan.
  void updateSurahAyats(int surahId, List<Ayat?> ayats) {
    if (_currentSurah?.id != surahId) {
      return;
    }
    _currentAyats = List<Ayat?>.from(ayats);
    _fillNextQueue();
  }

  Future<Uint8List?> fetchAudio(int id) async {
    try {
      final url = Uri.parse("http://127.0.0.1:4020/stream-ayat/$id");
      final res = await get(url);
      if (res.statusCode == 200) {
        return res.bodyBytes;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> _fetchNextAudio(_AyatStreamData ayatStream) async {
    final buffer = await fetchAudio(ayatStream.data.id);
    ayatStream.audioBuffer = buffer;
    ayatStream.future = null;
  }

  void _recordRecentSurah(SurahPrev surah) {
    _recentSurahs.removeWhere((item) => item.id == surah.id);
    _recentSurahs.insert(0, surah);
    if (_recentSurahs.length > 6) {
      _recentSurahs.removeLast();
    }
  }

  void _fillNextQueue() {
    if (_current == null || _currentSurah == null) {
      return;
    }

    int startNo = _nexts.isEmpty ? _current!.data.no : _nexts.last.data.no;
    while (_nexts.length < 3 && startNo < _currentSurah!.ayatCount) {
      final nextIndex = startNo;
      if (nextIndex >= _currentAyats.length) {
        break;
      }
      final nextAyat = _currentAyats[nextIndex];
      if (nextAyat == null) {
        break;
      }
      final item = _AyatStreamData(nextAyat);
      item.future = _fetchNextAudio(item);
      _nexts.add(item);
      startNo = nextAyat.no;
    }
  }

  /// Memutar surah dari ayat ke-1, atau toggle pause/resume jika surah yang sama sedang aktif.
  Future<void> playSurahFromStart(SurahPrev surah, List<Ayat?> ayats) async {
    if (_currentSurah?.id == surah.id && _current != null && _state != AudioStreamState.stop) {
      await togglePlayPause();
      return;
    }
    if (ayats.isEmpty || ayats[0] == null) {
      return;
    }
    await playAyat(surah, ayats, 0);
  }

  /// Memutar ayat tertentu pada suatu surah dan menyiapkan antrean buffering berikutnya.
  Future<void> playAyat(SurahPrev surah, List<Ayat?> ayats, int index) async {
    if (index < 0 || index >= ayats.length) {
      return;
    }
    final ayat = ayats[index];
    if (ayat == null) {
      return;
    }

    if (_currentSurah?.id == surah.id &&
        _current?.data.id == ayat.id &&
        _state != AudioStreamState.stop) {
      await togglePlayPause();
      return;
    }

    final requestId = ++_playRequestId;
    _currentSurah = surah;
    _currentAyats = List<Ayat?>.from(ayats);
    _recordRecentSurah(surah);

    _prevs.clear();
    _nexts.clear();
    _current = _AyatStreamData(ayat);
    _currentPosition = Duration.zero;
    _currentDuration = Duration.zero;
    _isLoading = true;
    notifyListeners();

    final buffer = await fetchAudio(ayat.id);
    if (requestId != _playRequestId) {
      return;
    }
    if (buffer == null) {
      _isLoading = false;
      _state = AudioStreamState.stop;
      notifyListeners();
      return;
    }

    _current!.audioBuffer = buffer;
    await _player.stop();
    await _player.play(BytesSource(buffer));
    if (requestId != _playRequestId) {
      return;
    }

    _isLoading = false;
    _fillNextQueue();
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (!hasTrack) {
      return;
    }
    if (_state == AudioStreamState.play) {
      await _player.pause();
    } else if (_state == AudioStreamState.pause) {
      await _player.resume();
    } else if (_state == AudioStreamState.pauseCompleted || _state == AudioStreamState.stop) {
      if (_current?.audioBuffer != null) {
        await _player.play(BytesSource(_current!.audioBuffer!));
      } else if (_current != null && _currentSurah != null) {
        final idx = _current!.data.no - 1;
        await playAyat(_currentSurah!, _currentAyats, idx);
      }
    }
  }

  Future<void> startPrevAudio() async {
    if (_current == null || _currentSurah == null || _current!.data.no <= 1) {
      return;
    }

    final requestId = ++_playRequestId;
    _isLoading = true;
    notifyListeners();

    late _AyatStreamData streamData;
    if (_prevs.isEmpty) {
      final prevIndex = _current!.data.no - 2;
      if (prevIndex < 0 || prevIndex >= _currentAyats.length || _currentAyats[prevIndex] == null) {
        _isLoading = false;
        notifyListeners();
        return;
      }
      streamData = _AyatStreamData(_currentAyats[prevIndex]!);
      final buffer = await fetchAudio(streamData.data.id);
      if (requestId != _playRequestId) {
        return;
      }
      if (buffer == null) {
        _isLoading = false;
        notifyListeners();
        return;
      }
      streamData.audioBuffer = buffer;
    } else {
      streamData = _prevs.removeLast();
    }

    _nexts.addFirst(_current!);
    _current = streamData;
    if (_nexts.length > 3) {
      _nexts.removeLast();
    }

    _currentPosition = Duration.zero;
    _currentDuration = Duration.zero;
    await _player.stop();
    await _player.play(BytesSource(streamData.audioBuffer!));
    _isLoading = false;
    notifyListeners();
  }

  Future<void> startNextAudio() async {
    if (_current == null || _currentSurah == null) {
      return;
    }

    _fillNextQueue();
    final requestId = ++_playRequestId;

    if (_nexts.isEmpty) {
      final nextIndex = _current!.data.no;
      if (nextIndex >= _currentAyats.length || _currentAyats[nextIndex] == null) {
        return;
      }
      final fallbackItem = _AyatStreamData(_currentAyats[nextIndex]!);
      fallbackItem.future = _fetchNextAudio(fallbackItem);
      _nexts.add(fallbackItem);
    }

    _isLoading = true;
    notifyListeners();

    final streamData = _nexts.removeFirst();
    if (streamData.audioBuffer == null && streamData.future != null) {
      await streamData.future!;
    }
    if (requestId != _playRequestId) {
      return;
    }

    if (streamData.audioBuffer == null) {
      final buffer = await fetchAudio(streamData.data.id);
      if (requestId != _playRequestId) {
        return;
      }
      if (buffer == null) {
        _isLoading = false;
        notifyListeners();
        return;
      }
      streamData.audioBuffer = buffer;
    }

    _prevs.add(_current!);
    _current = streamData;
    if (_prevs.length > 3) {
      _prevs.removeFirst();
    }

    _fillNextQueue();
    _currentPosition = Duration.zero;
    _currentDuration = Duration.zero;
    await _player.stop();
    await _player.play(BytesSource(streamData.audioBuffer!));
    _isLoading = false;
    notifyListeners();
  }

  Future<void> seek(Duration position) async {
    await _player.seek(position);
    _currentPosition = position;
    notifyListeners();
  }

  Future<void> stop() async {
    _playRequestId++;
    await _player.stop();
    _prevs.clear();
    _nexts.clear();
    _current = null;
    _currentSurah = null;
    _currentPosition = Duration.zero;
    _currentDuration = Duration.zero;
    _state = AudioStreamState.stop;
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
