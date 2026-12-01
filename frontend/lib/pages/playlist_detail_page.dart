import 'package:flutter/material.dart';
import 'package:sofgo/controllers/playlist_controller.dart';
import 'package:sofgo/controllers/surah_controller.dart';
import 'package:sofgo/models/playlist.dart';
import 'package:sofgo/models/surah_prev.dart';
import 'package:sofgo/pages/ayats_page.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/create_playlist_dialog.dart';
import 'package:sofgo/widgets/mini_player.dart';
import 'package:sofgo/widgets/playlist_cover.dart';

/// Halaman detail Playlist bergaya Spotify.
class PlaylistDetailPage extends StatefulWidget {
  final Playlist playlist;

  const PlaylistDetailPage({
    super.key,
    required this.playlist,
  });

  @override
  State<PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends State<PlaylistDetailPage> {
  bool _isLoadingItems = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([
      SurahController.instance.ensureLoaded(),
      PlaylistController.instance.fetchPlaylistItems(widget.playlist.id),
    ]);
    if (mounted) {
      setState(() {
        _isLoadingItems = false;
      });
    }
  }

  SurahPrev? _findSurah(int surahId) {
    final list = SurahController.instance.surahs;
    if (surahId >= 0 && surahId < list.length) {
      return list[surahId];
    }
    return null;
  }

  Future<void> _confirmDeletePlaylist() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Hapus Playlist?',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Playlist "${widget.playlist.name}" dan daftar surah di dalamnya akan dihapus permanen.',
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final deleted =
        await PlaylistController.instance.deletePlaylist(widget.playlist.id);
    if (!mounted) {
      return;
    }
    if (deleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Playlist "${widget.playlist.name}" dihapus')),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus playlist')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final playlistCtrl = PlaylistController.instance;
    final surahCtrl = SurahController.instance;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: ListenableBuilder(
        listenable: Listenable.merge([playlistCtrl, surahCtrl]),
        builder: (context, _) {
          final currentPlaylist = playlistCtrl.playlists.firstWhere(
            (p) => p.id == widget.playlist.id,
            orElse: () => widget.playlist,
          );
          final surahIds = playlistCtrl.itemsForPlaylist(widget.playlist.id);

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 205,
                backgroundColor: AppTheme.background,
                surfaceTintColor: Colors.transparent,
                title: Text(
                  currentPlaylist.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                actions: [
                  IconButton(
                    tooltip: 'Edit Playlist',
                    onPressed: () async {
                      final updated = await showEditPlaylistDialog(
                        context,
                        currentPlaylist,
                      );
                      if (!context.mounted || updated == null) {
                        return;
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Playlist "${updated.name}" diperbarui'),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus Playlist',
                    onPressed: _confirmDeletePlaylist,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppTheme.textPrimary,
                    ),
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
                            PlaylistCover(
                              coverUrl: currentPlaylist.coverUrl,
                              size: 76,
                              borderRadius: 10,
                              iconSize: 34,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    currentPlaylist.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  if (currentPlaylist.description != null &&
                                      currentPlaylist.description!
                                          .trim()
                                          .isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      currentPlaylist.description!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    '${surahIds.length} Surah dalam playlist',
                                    style: const TextStyle(
                                      color: AppTheme.primary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_isLoadingItems && surahIds.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: AppTheme.primary),
                  ),
                )
              else if (surahIds.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.queue_music_rounded,
                            size: 52,
                            color: AppTheme.textSecondary,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Playlist masih kosong',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Buka surah apa saja lalu tekan ikon "Tambah ke Playlist" di bagian atas halaman surah.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final surahId = surahIds[index];
                      final surah = _findSurah(surahId);

                      if (surah == null) {
                        return ListTile(
                          title: Text(
                            'Surah #${surahId + 1}',
                            style: const TextStyle(color: AppTheme.textPrimary),
                          ),
                        );
                      }

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => AyatsPage(data: surah),
                            ),
                          );
                        },
                        leading: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${surah.no}',
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        title: Text(
                          surah.name,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 15.5,
                          ),
                        ),
                        subtitle: Text(
                          surah.subtitleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: 'Hapus dari playlist',
                          onPressed: () async {
                            final ok = await playlistCtrl.removeSurahFromPlaylist(
                              widget.playlist.id,
                              surahId,
                            );
                            if (!context.mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? '${surah.name} dihapus dari playlist'
                                      : 'Gagal menghapus surah',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.remove_circle_outline_rounded,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      );
                    },
                    childCount: surahIds.length,
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: MiniPlayer(
          onOpenSurah: (surah) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => AyatsPage(data: surah),
              ),
            );
          },
        ),
      ),
    );
  }
}
