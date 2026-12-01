import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sofgo/controllers/audio_controller.dart';
import 'package:sofgo/controllers/surah_controller.dart';
import 'package:sofgo/models/login_session.dart';
import 'package:sofgo/models/surah_prev.dart';
import 'package:sofgo/pages/ayats_page.dart';
import 'package:sofgo/pages/doa_page.dart';
import 'package:sofgo/pages/prayer_schedule_page.dart';
import 'package:sofgo/pages/qibla_compass_page.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/mini_player.dart';
import 'package:sofgo/widgets/user_avatar.dart';

enum _SearchCategoryType {
  juzAmma,
  makkiyah,
  madaniyah,
  surahPendek,
  surahPilihan,
  murottal,
  doaDzikir,
  shalatKiblat,
}

class _BrowseCategory {
  final String title;
  final String description;
  final Color color;
  final IconData icon;
  final _SearchCategoryType type;

  const _BrowseCategory({
    required this.title,
    required this.description,
    required this.color,
    required this.icon,
    required this.type,
  });
}

/// Tab 1: Halaman Search / Cari bergaya Spotify dengan kategori interaktif.
class SearchPage extends StatefulWidget {
  final LoginSession? loginSession;
  final VoidCallback onAvatarTap;

  const SearchPage({
    super.key,
    required this.loginSession,
    required this.onAvatarTap,
  });

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  static const List<_BrowseCategory> _categories = [
    _BrowseCategory(
      title: 'Juz Amma',
      description: 'Kumpulan surah Juz ke-30 (Surah 78–114)',
      color: Color(0xFF10B981),
      icon: Icons.auto_stories_rounded,
      type: _SearchCategoryType.juzAmma,
    ),
    _BrowseCategory(
      title: 'Makkiyah',
      description: 'Surah-surah yang diturunkan di Mekah',
      color: Color(0xFF0D9488),
      icon: Icons.mosque_rounded,
      type: _SearchCategoryType.makkiyah,
    ),
    _BrowseCategory(
      title: 'Madaniyah',
      description: 'Surah-surah yang diturunkan di Madinah',
      color: Color(0xFF2563EB),
      icon: Icons.menu_book_rounded,
      type: _SearchCategoryType.madaniyah,
    ),
    _BrowseCategory(
      title: 'Surah Pendek',
      description: 'Surah dengan maksimal 20 ayat',
      color: Color(0xFF7C3AED),
      icon: Icons.bolt_rounded,
      type: _SearchCategoryType.surahPendek,
    ),
    _BrowseCategory(
      title: 'Surah Pilihan',
      description: 'Al-Fatihah, Al-Kahfi, Yasin, Ar-Rahman, Al-Waqiah, Al-Mulk',
      color: Color(0xFFD97706),
      icon: Icons.star_rounded,
      type: _SearchCategoryType.surahPilihan,
    ),
    _BrowseCategory(
      title: 'Murottal',
      description: 'Putar lantunan murottal Al-Quran lengkap',
      color: Color(0xFFE11D48),
      icon: Icons.headphones_rounded,
      type: _SearchCategoryType.murottal,
    ),
    _BrowseCategory(
      title: 'Doa & Dzikir',
      description: 'Kumpulan doa & dzikir harian dari EQuran.id',
      color: Color(0xFF059669),
      icon: Icons.volunteer_activism_rounded,
      type: _SearchCategoryType.doaDzikir,
    ),
    _BrowseCategory(
      title: 'Jadwal Shalat & Kiblat',
      description: 'Waktu shalat daerah Indonesia & kompas arah Kiblat',
      color: Color(0xFF0284C7),
      icon: Icons.mosque_rounded,
      type: _SearchCategoryType.shalatKiblat,
    ),
  ];

  @override
  void initState() {
    super.initState();
    SurahController.instance.ensureLoaded();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCategoryPage(_BrowseCategory category) {
    if (category.type == _SearchCategoryType.doaDzikir) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const DoaPage()),
      );
      return;
    }
    if (category.type == _SearchCategoryType.shalatKiblat) {
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppTheme.surfaceElevated,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (sheetContext) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.textMuted,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFF1F3B31),
                      child: Icon(
                        Icons.mosque_rounded,
                        color: AppTheme.spotifyGreen,
                      ),
                    ),
                    title: const Text(
                      'Jadwal Shalat',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Waktu shalat harian & countdown',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const PrayerSchedulePage(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFF1F3B31),
                      child: Icon(
                        Icons.explore_rounded,
                        color: AppTheme.spotifyGreen,
                      ),
                    ),
                    title: const Text(
                      'Arah Kiblat',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Kompas gyro & jarak ke Makkah',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const QiblaCompassPage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
      return;
    }

    SurahController.instance.ensureLoaded();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _CategoryResultsPage(category: category),
      ),
    );
  }

  List<SurahPrev> _filterByQuery(List<SurahPrev> all, String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) {
      return const [];
    }
    return all.where((s) {
      final meaningMatch =
          s.meaning != null && s.meaning!.toLowerCase().contains(q);
      final fromMatch = s.from != null && s.from!.toLowerCase().contains(q);
      return s.name.toLowerCase().contains(q) ||
          meaningMatch ||
          fromMatch ||
          s.no.toString().contains(q) ||
          s.arabName.contains(rawQuery.trim());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final surahCtrl = SurahController.instance;
    final audioCtrl = AudioController.instance;

    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: Listenable.merge([surahCtrl, audioCtrl]),
        builder: (context, _) {
          final isSearching = _query.trim().isNotEmpty;
          final results = isSearching
              ? _filterByQuery(surahCtrl.loadedSurahs, _query)
              : <SurahPrev>[];

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
                      const Text(
                        'Cari',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _query = value;
                        });
                      },
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Cari surah, arti, atau nomor...',
                        hintStyle: const TextStyle(
                          color: Color(0xFF535353),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: Colors.black87,
                          size: 24,
                        ),
                        suffixIcon: isSearching
                            ? IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _query = '';
                                  });
                                },
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.black87,
                                  size: 20,
                                ),
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (!isSearching) ...[
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Text(
                      'Mulai menjelajah',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: 95,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final category = _categories[index];
                        return _CategoryCard(
                          category: category,
                          onTap: () => _openCategoryPage(category),
                        );
                      },
                      childCount: _categories.length,
                    ),
                  ),
                ),
              ] else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${results.length} hasil ditemukan',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (!surahCtrl.isFullyLoaded)
                          const Text(
                            'Memuat semua surah...',
                            style: TextStyle(
                              color: AppTheme.primary,
                              fontSize: 11.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (results.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'Tidak ada surah yang cocok',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final surah = results[index];
                      final isPlayingThis =
                          audioCtrl.currentSurah?.id == surah.id &&
                          audioCtrl.isPlaying;

                        return _SearchSurahTile(
                          surah: surah,
                          isPlayingThis: isPlayingThis,
                        );
                    }, childCount: results.length),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SearchSurahTile extends StatelessWidget {
  final SurahPrev surah;
  final bool isPlayingThis;
  final bool showPlayTrailing;

  const _SearchSurahTile({
    required this.surah,
    required this.isPlayingThis,
    this.showPlayTrailing = false,
  });

  @override
  Widget build(BuildContext context) {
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
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          gradient: isPlayingThis ? AppTheme.emeraldGradient : null,
          color: isPlayingThis ? null : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(6),
        ),
        alignment: Alignment.center,
        child: Text(
          '${surah.no}',
          style: TextStyle(
            color: isPlayingThis ? Colors.white : AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      title: Text(
        surah.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isPlayingThis ? AppTheme.primary : AppTheme.textPrimary,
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
      trailing: showPlayTrailing
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  surah.arabName,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: isPlayingThis
                        ? AppTheme.primary
                        : AppTheme.textSecondary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isPlayingThis
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_filled_rounded,
                  color: AppTheme.primary,
                  size: 30,
                ),
              ],
            )
          : Text(
              surah.arabName,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                color: isPlayingThis ? AppTheme.primary : AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
    );
  }
}

class _CategoryResultsPage extends StatelessWidget {
  final _BrowseCategory category;

  const _CategoryResultsPage({required this.category});

  static const Set<int> _featuredNos = {1, 18, 36, 55, 56, 67};

  List<SurahPrev> _filterSurahs(List<SurahPrev> all) {
    switch (category.type) {
      case _SearchCategoryType.juzAmma:
        return all.where((s) => s.no >= 78 && s.no <= 114).toList();
      case _SearchCategoryType.makkiyah:
        return all
            .where((s) => s.from?.toLowerCase() == 'mekah')
            .toList();
      case _SearchCategoryType.madaniyah:
        return all
            .where((s) => s.from?.toLowerCase() == 'madinah')
            .toList();
      case _SearchCategoryType.surahPendek:
        return all.where((s) => s.ayatCount <= 20).toList();
      case _SearchCategoryType.surahPilihan:
        return all.where((s) => _featuredNos.contains(s.no)).toList();
      case _SearchCategoryType.murottal:
      case _SearchCategoryType.doaDzikir:
      case _SearchCategoryType.shalatKiblat:
        return all;
    }
  }

  @override
  Widget build(BuildContext context) {
    final surahCtrl = SurahController.instance;
    final audioCtrl = AudioController.instance;
    final isMurottal = category.type == _SearchCategoryType.murottal;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: ListenableBuilder(
        listenable: Listenable.merge([surahCtrl, audioCtrl]),
        builder: (context, _) {
          final filtered = _filterSurahs(surahCtrl.loadedSurahs);

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 195,
                backgroundColor: AppTheme.background,
                surfaceTintColor: Colors.transparent,
                title: Text(
                  category.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          category.color,
                          category.color.withValues(alpha: 0.45),
                          AppTheme.background,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 48, 20, 16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  category.icon,
                                  color: Colors.white,
                                  size: 28,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    category.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              category.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${filtered.length} surah ditemukan',
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (filtered.isEmpty && surahCtrl.isFetching)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: AppTheme.primary),
                  ),
                )
              else if (filtered.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      'Belum ada surah pada kategori ini',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final surah = filtered[index];
                      final isPlayingThis =
                          audioCtrl.currentSurah?.id == surah.id &&
                              audioCtrl.isPlaying;
                      return _SearchSurahTile(
                        surah: surah,
                        isPlayingThis: isPlayingThis,
                        showPlayTrailing: isMurottal,
                      );
                    },
                    childCount: filtered.length,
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

class _CategoryCard extends StatelessWidget {
  final _BrowseCategory category;
  final VoidCallback onTap;

  const _CategoryCard({required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: category.color,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              right: -12,
              bottom: -10,
              child: Transform.rotate(
                angle: 0.42,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Transform.rotate(
                    angle: -math.pi / 16,
                    child: Icon(
                      category.icon,
                      color: Colors.white.withValues(alpha: 0.92),
                      size: 34,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 36, 12),
              child: Text(
                category.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
