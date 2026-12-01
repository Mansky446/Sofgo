import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart';
import 'package:sofgo/controllers/audio_controller.dart';
import 'package:sofgo/controllers/playlist_controller.dart';
import 'package:sofgo/controllers/preferences_controller.dart';
import 'package:sofgo/controllers/saved_ayat_controller.dart';
import 'package:sofgo/models/ayat.dart';
import 'package:sofgo/models/surah_prev.dart';
import 'package:sofgo/services/auth_service.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/create_playlist_dialog.dart';
import 'package:sofgo/widgets/mini_player.dart';
import 'package:sofgo/widgets/playlist_cover.dart';

class _AyatCard extends StatelessWidget {
  final Ayat? data;
  final bool isCurrentAyat;
  final bool isPlaying;
  final bool isLoading;
  final bool isBookmarked;
  final double arabicFontSize;
  final String? arabicFontFamily;
  final VoidCallback? onPlayTap;
  final VoidCallback? onBookmarkTap;

  const _AyatCard({
    required this.data,
    required this.isCurrentAyat,
    required this.isPlaying,
    required this.isLoading,
    required this.isBookmarked,
    required this.arabicFontSize,
    required this.arabicFontFamily,
    required this.onPlayTap,
    required this.onBookmarkTap,
  });

  @override
  Widget build(BuildContext context) {
    if (data == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Container(
          height: 132,
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 220,
                height: 18,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 180,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final ayat = data!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: isCurrentAyat
              ? AppTheme.primary.withValues(alpha: 0.12)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isCurrentAyat
                ? AppTheme.primary.withValues(alpha: 0.55)
                : AppTheme.divider,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: isCurrentAyat ? AppTheme.emeraldGradient : null,
                    color: isCurrentAyat ? null : AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${ayat.no}',
                    style: TextStyle(
                      color: isCurrentAyat
                          ? Colors.white
                          : AppTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: isBookmarked ? 'Hapus bookmark' : 'Simpan ayat',
                  onPressed: onBookmarkTap,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: isBookmarked
                        ? AppTheme.primary
                        : AppTheme.textSecondary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: isPlaying ? 'Jeda ayat' : 'Putar ayat ${ayat.no}',
                  onPressed: onPlayTap,
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    backgroundColor: isCurrentAyat
                        ? AppTheme.primary
                        : AppTheme.surfaceElevated,
                    foregroundColor: isCurrentAyat
                        ? Colors.black
                        : AppTheme.textPrimary,
                  ),
                  icon: isCurrentAyat && isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : Icon(
                          isCurrentAyat && isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 20,
                        ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              ayat.arabText,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: arabicFontSize,
                fontFamily: arabicFontFamily,
                height: 1.85,
                fontWeight: FontWeight.w500,
              ),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 14),
            if (ayat.text.trim().isNotEmpty) ...[
              Text(
                ayat.text,
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontSize: 13.5,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
            ],
            Text(
              ayat.indoText,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AyatsPage extends StatefulWidget {
  final SurahPrev data;
  final bool autoPlay;
  const AyatsPage({super.key, required this.data, this.autoPlay = false});

  @override
  State<AyatsPage> createState() => _AyatsPageState();
}

class _AyatsPageState extends State<AyatsPage> {
  List<Ayat?> _ayats = [];
  int _fetchedCount = 0;
  bool _hasError = false;

  Future<void> fetchNextData() async {
    try {
      final url = Uri.parse(
        "http://127.0.0.1:4020/surah/${widget.data.id}/ayat?from=$_fetchedCount",
      );
      final res = await get(url);

      if (!mounted) {
        return;
      }

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        int nextFetchedCount = data["fetchedCount"];

        for (var ayat in data["data"]) {
          _ayats[ayat["no"] - 1] = Ayat(
            ayat["id"],
            ayat["no"],
            ayat["text"],
            ayat["arabText"],
            ayat["indoText"],
          );
        }

        _fetchedCount += nextFetchedCount;
        AudioController.instance.updateSurahAyats(widget.data.id, _ayats);
      }
      setState(() {});
      if (_fetchedCount < widget.data.ayatCount) {
        fetchNextData();
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {});
    }
  }

  Future<void> fetchInitData() async {
    setState(() {
      _hasError = false;
    });
    try {
      final url = Uri.parse(
        "http://127.0.0.1:4020/surah/${widget.data.id}/init-ayat",
      );
      final res = await get(url);

      if (!mounted) {
        return;
      }

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);

        _fetchedCount = data["fetchedCount"];
        _ayats = List.filled(widget.data.ayatCount, null);

        for (var ayat in data["data"]) {
          _ayats[ayat["no"] - 1] = Ayat(
            ayat["id"],
            ayat["no"],
            ayat["text"],
            ayat["arabText"],
            ayat["indoText"],
          );
        }
        AudioController.instance.updateSurahAyats(widget.data.id, _ayats);
        setState(() {});
        if (widget.autoPlay && _ayats.isNotEmpty && _ayats[0] != null) {
          AudioController.instance.playSurahFromStart(widget.data, _ayats);
        }
        if (_fetchedCount < widget.data.ayatCount) {
          fetchNextData();
        }
      } else {
        setState(() {
          _hasError = true;
        });
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _hasError = true;
      });
    }
  }

  Future<void> _showAddToPlaylistSheet() async {
    final creds = await AuthService.readStoredCredentials();
    if (!mounted) {
      return;
    }
    if (creds == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan masuk terlebih dahulu untuk menambah ke playlist'),
        ),
      );
      return;
    }

    final playlistCtrl = PlaylistController.instance;
    await playlistCtrl.fetchPlaylists();
    if (!mounted) {
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: playlistCtrl,
          builder: (context, _) {
            final playlists = playlistCtrl.playlists;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.textMuted,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Tambah ${widget.data.name} ke Playlist',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.add_rounded, color: Colors.black),
                      ),
                      title: const Text(
                        'Buat Playlist Baru',
                        style: TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () async {
                        final created = await showCreatePlaylistDialog(context);
                        if (created == null) {
                          return;
                        }
                        try {
                          await playlistCtrl.addSurahToPlaylist(
                            created.id,
                            widget.data.id,
                          );
                          if (!sheetContext.mounted) {
                            return;
                          }
                          Navigator.of(sheetContext).pop();
                          if (!mounted) {
                            return;
                          }
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${widget.data.name} ditambahkan ke "${created.name}"',
                              ),
                            ),
                          );
                        } on AuthException catch (e) {
                          if (!mounted) {
                            return;
                          }
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(content: Text(e.message)),
                          );
                        }
                      },
                    ),
                    if (playlists.isNotEmpty) const Divider(color: AppTheme.divider),
                    if (playlists.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Belum ada playlist. Buat playlist baru di atas.',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 260),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: playlists.length,
                          itemBuilder: (context, index) {
                            final pl = playlists[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: PlaylistCover(
                                coverUrl: pl.coverUrl,
                                size: 44,
                                borderRadius: 8,
                                iconSize: 22,
                              ),
                              title: Text(
                                pl.name,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${pl.itemCount} surah',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              onTap: () async {
                                try {
                                  await playlistCtrl.addSurahToPlaylist(
                                    pl.id,
                                    widget.data.id,
                                  );
                                  if (!sheetContext.mounted) {
                                    return;
                                  }
                                  Navigator.of(sheetContext).pop();
                                  if (!mounted) {
                                    return;
                                  }
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${widget.data.name} ditambahkan ke "${pl.name}"',
                                      ),
                                    ),
                                  );
                                } on AuthException catch (e) {
                                  if (!mounted) {
                                    return;
                                  }
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    SnackBar(content: Text(e.message)),
                                  );
                                }
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _handleToggleBookmark(Ayat ayat) async {
    try {
      final isNowSaved = await SavedAyatController.instance.toggleSaveAyat(
        widget.data.id,
        ayat.no,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isNowSaved
                ? '${widget.data.name} Ayat ${ayat.no} disimpan'
                : '${widget.data.name} Ayat ${ayat.no} dihapus dari simpanan',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    PreferencesController.instance.saveLastRead(widget.data);
    fetchInitData();
  }

  @override
  Widget build(BuildContext context) {
    final audio = AudioController.instance;
    final savedCtrl = SavedAyatController.instance;
    final prefsCtrl = PreferencesController.instance;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: ListenableBuilder(
        listenable: Listenable.merge([audio, savedCtrl, prefsCtrl]),
        builder: (context, _) {
          final isSurahActive = audio.currentSurah?.id == widget.data.id &&
              audio.streamState != AudioStreamState.stop;
          final isSurahPlaying = isSurahActive && audio.isPlaying;
          final canPlayFirst = _ayats.isNotEmpty && _ayats[0] != null;

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 210,
                backgroundColor: AppTheme.background,
                surfaceTintColor: Colors.transparent,
                title: Text(
                  widget.data.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                actions: [
                  IconButton(
                    tooltip: 'Tambah ke Playlist',
                    onPressed: _showAddToPlaylistSheet,
                    icon: const Icon(Icons.playlist_add_rounded, size: 26),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF065F46),
                          Color(0xFF0B2E24),
                          AppTheme.background,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 48, 20, 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.data.arabName,
                                    textDirection: TextDirection.rtl,
                                    style: const TextStyle(
                                      color: AppTheme.primary,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.data.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Surah ke-${widget.data.no} • ${widget.data.ayatCount} Ayat',
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: canPlayFirst
                                  ? () => audio.playSurahFromStart(
                                        widget.data,
                                        _ayats,
                                      )
                                  : null,
                              child: Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: canPlayFirst
                                      ? AppTheme.primary
                                      : AppTheme.surfaceElevated,
                                  boxShadow: [
                                    if (canPlayFirst)
                                      BoxShadow(
                                        color: AppTheme.primary
                                            .withValues(alpha: 0.35),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: isSurahActive && audio.isLoading
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.black,
                                        ),
                                      )
                                    : Icon(
                                        isSurahPlaying
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                        color: canPlayFirst
                                            ? Colors.black
                                            : AppTheme.textMuted,
                                        size: 34,
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_hasError && _fetchedCount == 0)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          size: 46,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Gagal memuat ayat surah',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: fetchInitData,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.black,
                          ),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final ayat = _ayats[index];
                      final isCurrentAyat = ayat != null &&
                          audio.currentSurah?.id == widget.data.id &&
                          audio.currentAyat?.id == ayat.id &&
                          audio.streamState != AudioStreamState.stop;
                      final isBookmarked = ayat != null &&
                          savedCtrl.isSaved(widget.data.id, ayat.no);

                      return _AyatCard(
                        data: ayat,
                        isCurrentAyat: isCurrentAyat,
                        isPlaying: isCurrentAyat && audio.isPlaying,
                        isLoading: isCurrentAyat && audio.isLoading,
                        isBookmarked: isBookmarked,
                        arabicFontSize: prefsCtrl.arabicFontSize,
                        arabicFontFamily: prefsCtrl.resolvedArabicFontFamily,
                        onPlayTap: ayat == null
                            ? null
                            : () => audio.playAyat(widget.data, _ayats, index),
                        onBookmarkTap: ayat == null
                            ? null
                            : () => _handleToggleBookmark(ayat),
                      );
                    },
                    childCount: _ayats.length,
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          );
        },
      ),
      bottomNavigationBar: const SafeArea(
        top: false,
        child: MiniPlayer(),
      ),
    );
  }
}
