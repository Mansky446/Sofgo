import 'package:flutter/material.dart';
import 'package:sofgo/controllers/audio_controller.dart';
import 'package:sofgo/models/surah_prev.dart';
import 'package:sofgo/theme/app_theme.dart';

/// Mini-player persisten ala Spotify yang menampilkan track murottal aktif.
class MiniPlayer extends StatelessWidget {
  final void Function(SurahPrev surah)? onOpenSurah;

  const MiniPlayer({
    super.key,
    this.onOpenSurah,
  });

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _showNowPlayingSheet(BuildContext context) {
    final audio = AudioController.instance;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: audio,
          builder: (context, _) {
            final surah = audio.currentSurah;
            final ayat = audio.currentAyat;
            if (surah == null || ayat == null) {
              return const SizedBox.shrink();
            }

            final maxMs = audio.duration.inMilliseconds > 0
                ? audio.duration.inMilliseconds.toDouble()
                : 1.0;
            final posMs = audio.position.inMilliseconds
                .toDouble()
                .clamp(0.0, maxMs);

            return Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0A3D2E), AppTheme.background],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.textMuted,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
                        ),
                        Column(
                          children: [
                            const Text(
                              'SEDANG DIPUTAR',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              surah.name,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        if (onOpenSurah != null)
                          IconButton(
                            tooltip: 'Buka Surah',
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              onOpenSurah!(surah);
                            },
                            icon: const Icon(Icons.menu_book_rounded),
                          )
                        else
                          const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.surface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppTheme.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            ayat.arabText,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.center,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 24,
                              height: 1.7,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            ayat.indoText,
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${surah.name} • Ayat ${ayat.no}',
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${surah.arabName} (${ayat.no}/${surah.ayatCount})',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          tooltip: 'Hentikan Audio',
                          onPressed: () {
                            audio.stop();
                            Navigator.of(sheetContext).pop();
                          },
                          icon: const Icon(
                            Icons.stop_circle_outlined,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppTheme.primary,
                        inactiveTrackColor: AppTheme.surfaceHighlight,
                        thumbColor: AppTheme.textPrimary,
                        trackHeight: 4,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                      ),
                      child: Slider(
                        value: posMs,
                        min: 0.0,
                        max: maxMs,
                        onChanged: audio.duration.inMilliseconds > 0
                            ? (value) {
                                audio.seek(Duration(milliseconds: value.floor()));
                              }
                            : null,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(audio.position),
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            _formatDuration(audio.duration),
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          iconSize: 36,
                          onPressed: audio.hasPrev ? audio.startPrevAudio : null,
                          icon: Icon(
                            Icons.skip_previous_rounded,
                            color: audio.hasPrev
                                ? AppTheme.textPrimary
                                : AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(width: 20),
                        GestureDetector(
                          onTap: audio.isLoading ? null : audio.togglePlayPause,
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.primary,
                            ),
                            alignment: Alignment.center,
                            child: audio.isLoading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.black,
                                    ),
                                  )
                                : Icon(
                                    audio.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: Colors.black,
                                    size: 36,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        IconButton(
                          iconSize: 36,
                          onPressed: audio.hasNext ? audio.startNextAudio : null,
                          icon: Icon(
                            Icons.skip_next_rounded,
                            color: audio.hasNext
                                ? AppTheme.textPrimary
                                : AppTheme.textMuted,
                          ),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    final audio = AudioController.instance;
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        if (!audio.hasTrack) {
          return const SizedBox.shrink();
        }

        final surah = audio.currentSurah!;
        final ayat = audio.currentAyat!;

        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
          child: Material(
            color: const Color(0xFF282828),
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _showNowPlayingSheet(context),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: AppTheme.emeraldGradient,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${surah.no}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                surah.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Ayat ${ayat.no} dari ${surah.ayatCount}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.spotifyGreen,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: audio.isPlaying ? 'Jeda' : 'Putar',
                          visualDensity: VisualDensity.compact,
                          onPressed: audio.isLoading ? null : audio.togglePlayPause,
                          icon: audio.isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.textPrimary,
                                  ),
                                )
                              : Icon(
                                  audio.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: AppTheme.textPrimary,
                                  size: 28,
                                ),
                        ),
                        IconButton(
                          tooltip: 'Tutup pemutar',
                          visualDensity: VisualDensity.compact,
                          onPressed: audio.stop,
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppTheme.textSecondary,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ),
                  LinearProgressIndicator(
                    value: audio.isLoading ? null : audio.progress,
                    minHeight: 2.5,
                    backgroundColor: AppTheme.surfaceHighlight,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppTheme.spotifyGreen,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
