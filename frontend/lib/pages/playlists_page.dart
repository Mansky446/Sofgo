import 'package:flutter/material.dart';
import 'package:sofgo/controllers/playlist_controller.dart';
import 'package:sofgo/controllers/saved_ayat_controller.dart';
import 'package:sofgo/models/login_session.dart';
import 'package:sofgo/models/playlist.dart';
import 'package:sofgo/pages/playlist_detail_page.dart';
import 'package:sofgo/pages/saved_ayats_page.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/create_playlist_dialog.dart';
import 'package:sofgo/widgets/playlist_cover.dart';
import 'package:sofgo/widgets/user_avatar.dart';

/// Tab 2: Halaman "Koleksi Kamu" bergaya Your Library Spotify.
class PlaylistsPage extends StatefulWidget {
  final LoginSession? loginSession;
  final VoidCallback onAvatarTap;
  final VoidCallback onOpenSearch;
  final VoidCallback onOpenCreateSheet;

  const PlaylistsPage({
    super.key,
    required this.loginSession,
    required this.onAvatarTap,
    required this.onOpenSearch,
    required this.onOpenCreateSheet,
  });

  @override
  State<PlaylistsPage> createState() => _PlaylistsPageState();
}

class _PlaylistsPageState extends State<PlaylistsPage> {
  static const List<String> _filters = ['Playlist', 'Disimpan'];
  String? _selectedFilter;
  bool _isGridView = false;
  bool _sortAlphabetical = false;

  Future<void> _handleCreatePlaylist() async {
    if (widget.loginSession == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan masuk terlebih dahulu untuk membuat playlist'),
        ),
      );
      widget.onAvatarTap();
      return;
    }

    final created = await showCreatePlaylistDialog(context);
    if (!mounted || created == null) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Playlist "${created.name}" dibuat')),
    );
  }

  List<Playlist> _getSortedPlaylists(List<Playlist> raw) {
    final list = List<Playlist>.from(raw);
    if (_sortAlphabetical) {
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    return list;
  }

  Widget _buildPinnedSavedCard(int savedCount) {
    if (_isGridView) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const SavedAyatsPage()),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5B21B6), Color(0xFF10B981)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: Colors.white,
                    size: 46,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ayat Disimpan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(
                    Icons.push_pin_rounded,
                    size: 12,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Penanda & Favorit • $savedCount ayat',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const SavedAyatsPage()),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF5B21B6), Color(0xFF10B981)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.favorite_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ayat Disimpan',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.push_pin_rounded,
                        size: 13,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Penanda & Favorit • $savedCount ayat',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaylistListItem(Playlist item) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => PlaylistDetailPage(playlist: item),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            PlaylistCover(
              coverUrl: item.coverUrl,
              size: 64,
              borderRadius: 6,
              iconSize: 28,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Playlist • ${item.itemCount} surah',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaylistGridItem(Playlist item) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => PlaylistDetailPage(playlist: item),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: PlaylistCover(
                coverUrl: item.coverUrl,
                borderRadius: 8,
                iconSize: 44,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Playlist • ${item.itemCount} surah',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final playlistCtrl = PlaylistController.instance;
    final savedCtrl = SavedAyatController.instance;

    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: Listenable.merge([playlistCtrl, savedCtrl]),
        builder: (context, _) {
          final playlists = _getSortedPlaylists(playlistCtrl.playlists);
          final showPinned =
              _selectedFilter == null || _selectedFilter == 'Disimpan';
          final showPlaylists =
              _selectedFilter == null || _selectedFilter == 'Playlist';

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: widget.onAvatarTap,
                      child: UserAvatar(
                        name: widget.loginSession?.avatarSeedName,
                        avatarUrl: widget.loginSession?.avatarUrl,
                        radius: 17,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Koleksi Kamu',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cari',
                      onPressed: widget.onOpenSearch,
                      icon: const Icon(
                        Icons.search_rounded,
                        color: AppTheme.textPrimary,
                        size: 26,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Buat Playlist',
                      onPressed: _handleCreatePlaylist,
                      icon: const Icon(
                        Icons.add_rounded,
                        color: AppTheme.textPrimary,
                        size: 28,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _filters.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final filter = _filters[index];
                    final isSelected = _selectedFilter == filter;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedFilter = isSelected ? null : filter;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primary
                              : const Color(0xFF2A2A2A),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          filter,
                          style: TextStyle(
                            color: isSelected ? Colors.black : Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        setState(() {
                          _sortAlphabetical = !_sortAlphabetical;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 2,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.swap_vert_rounded,
                              size: 18,
                              color: AppTheme.textPrimary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _sortAlphabetical ? 'Alfabetis' : 'Terbaru',
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: _isGridView ? 'Tampilan Daftar' : 'Tampilan Grid',
                      onPressed: () {
                        setState(() {
                          _isGridView = !_isGridView;
                        });
                      },
                      icon: Icon(
                        _isGridView
                            ? Icons.list_rounded
                            : Icons.grid_view_rounded,
                        color: AppTheme.textPrimary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _isGridView
                    ? GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.76,
                        ),
                        itemCount: (showPinned ? 1 : 0) +
                            (showPlaylists ? playlists.length : 0),
                        itemBuilder: (context, index) {
                          if (showPinned && index == 0) {
                            return _buildPinnedSavedCard(savedCtrl.count);
                          }
                          final item = playlists[index - (showPinned ? 1 : 0)];
                          return _buildPlaylistGridItem(item);
                        },
                      )
                    : ListView(
                        padding: const EdgeInsets.only(bottom: 24),
                        children: [
                          if (showPinned) _buildPinnedSavedCard(savedCtrl.count),
                          if (showPlaylists) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Playlist Saya',
                                    style: TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: _handleCreatePlaylist,
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppTheme.primary,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                    ),
                                    icon: const Icon(Icons.add_rounded, size: 18),
                                    label: const Text(
                                      'Buat Playlist',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (widget.loginSession == null)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppTheme.divider),
                                  ),
                                  child: Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'Masuk ke akun untuk membuat dan menyinkronkan playlist surah Anda.',
                                          style: TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      FilledButton(
                                        onPressed: widget.onAvatarTap,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppTheme.primary,
                                          foregroundColor: Colors.black,
                                          shape: const StadiumBorder(),
                                        ),
                                        child: const Text(
                                          'Masuk',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else if (playlistCtrl.isLoading && playlists.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppTheme.primary,
                                  ),
                                ),
                              )
                            else if (playlists.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                                child: Text(
                                  'Belum ada playlist. Tekan "+ Buat Playlist" untuk memulai.',
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              )
                            else
                              ...playlists.map(_buildPlaylistListItem),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
