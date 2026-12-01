import 'package:flutter/material.dart';
import 'package:sofgo/controllers/audio_controller.dart';
import 'package:sofgo/controllers/preferences_controller.dart';
import 'package:sofgo/controllers/surah_controller.dart';
import 'package:sofgo/models/login_session.dart';
import 'package:sofgo/models/surah_prev.dart';
import 'package:sofgo/pages/ayats_page.dart';
import 'package:sofgo/pages/doa_page.dart';
import 'package:sofgo/pages/prayer_schedule_page.dart';
import 'package:sofgo/pages/qibla_compass_page.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/user_avatar.dart';

/// Tab 0: Halaman Home / Beranda bergaya Spotify dengan Filter Chips dinamis.
class SurahsPage extends StatefulWidget {
  final LoginSession? loginSession;
  final VoidCallback onLoginTap;
  final VoidCallback onAvatarTap;
  final VoidCallback onSettingsTap;

  const SurahsPage({
    super.key,
    required this.loginSession,
    required this.onLoginTap,
    required this.onAvatarTap,
    required this.onSettingsTap,
  });

  @override
  State<SurahsPage> createState() => _SurahsPageState();
}

class _SurahsPageState extends State<SurahsPage> {
  static const List<String> _filters = ['Semua', 'Surah', 'Juz', 'Murottal'];
  static const List<String> _surahSubFilters = [
    'Semua',
    'Makkiyah',
    'Madaniyah',
  ];
  static const List<String> _juzGroups = [
    'Juz Amma (78–114)',
    'Surah Pendek',
    'Surah Pilihan',
  ];

  static const Set<int> _featuredSurahNos = {1, 18, 36, 55, 56, 67, 78, 112};
  static const Set<int> _pilihanNos = {1, 18, 36, 55, 56, 67};

  static const List<List<Color>> _cardGradients = [
    [Color(0xFF10B981), Color(0xFF065F46)],
    [Color(0xFF0D9488), Color(0xFF115E59)],
    [Color(0xFF059669), Color(0xFF064E3B)],
    [Color(0xFF2563EB), Color(0xFF1E3A8A)],
    [Color(0xFF7C3AED), Color(0xFF4C1D95)],
    [Color(0xFFD97706), Color(0xFF78350F)],
  ];

  String _selectedFilter = 'Semua';
  String _selectedSurahSubFilter = 'Semua';
  String _selectedJuzGroup = 'Juz Amma (78–114)';

  @override
  void initState() {
    super.initState();
    SurahController.instance.ensureLoaded();
  }

  List<SurahPrev> _buildQuickPicks(
    List<SurahPrev?> allSlots,
    AudioController audio,
  ) {
    final result = <SurahPrev>[];
    final seenIds = <int>{};

    for (final s in audio.recentSurahs) {
      if (seenIds.add(s.id)) {
        result.add(s);
      }
      if (result.length >= 6) {
        return result;
      }
    }

    final loaded = allSlots.whereType<SurahPrev>().toList();
    for (final s in loaded) {
      if (_featuredSurahNos.contains(s.no) && seenIds.add(s.id)) {
        result.add(s);
      }
      if (result.length >= 6) {
        return result;
      }
    }

    for (final s in loaded) {
      if (seenIds.add(s.id)) {
        result.add(s);
      }
      if (result.length >= 6) {
        return result;
      }
    }
    return result;
  }

  List<SurahPrev> _buildCarouselSurahs(List<SurahPrev?> allSlots) {
    final loaded = allSlots.whereType<SurahPrev>().toList();
    final picked = loaded
        .where((s) => _featuredSurahNos.contains(s.no))
        .toList();
    if (picked.length >= 5) {
      return picked;
    }
    return loaded.take(8).toList();
  }

  List<SurahPrev?> _resolveVisibleSurahs(SurahController surahCtrl) {
    final loaded = surahCtrl.loadedSurahs;

    if (_selectedFilter == 'Surah') {
      if (_selectedSurahSubFilter == 'Makkiyah') {
        return loaded.where((s) => s.from?.toLowerCase() == 'mekah').toList();
      }
      if (_selectedSurahSubFilter == 'Madaniyah') {
        return loaded.where((s) => s.from?.toLowerCase() == 'madinah').toList();
      }
      return surahCtrl.surahs;
    }

    if (_selectedFilter == 'Juz') {
      switch (_selectedJuzGroup) {
        case 'Surah Pendek':
          return loaded.where((s) => s.ayatCount <= 20).toList();
        case 'Surah Pilihan':
          return loaded.where((s) => _pilihanNos.contains(s.no)).toList();
        case 'Juz Amma (78–114)':
        default:
          return loaded.where((s) => s.no >= 78 && s.no <= 114).toList();
      }
    }

    return surahCtrl.surahs;
  }

  Widget _buildTopHeaderRow() {
    final session = widget.loginSession;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          if (session != null)
            GestureDetector(
              onTap: widget.onAvatarTap,
              child: UserAvatar(
                name: session.avatarSeedName,
                avatarUrl: session.avatarUrl,
                radius: 17,
              ),
            )
          else
            FilledButton(
              onPressed: widget.onLoginTap,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.black,
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Masuk',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final filter = _filters[index];
                  final isSelected = _selectedFilter == filter;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedFilter = filter;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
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
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Pengaturan',
            visualDensity: VisualDensity.compact,
            onPressed: widget.onSettingsTap,
            icon: const Icon(
              Icons.settings_outlined,
              color: AppTheme.textPrimary,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSurahSubFilterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: _surahSubFilters.map((sub) {
          final selected = _selectedSurahSubFilter == sub;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(sub),
              selected: selected,
              onSelected: (_) {
                setState(() {
                  _selectedSurahSubFilter = sub;
                });
              },
              showCheckmark: false,
              backgroundColor: AppTheme.surfaceElevated,
              selectedColor: AppTheme.primary.withValues(alpha: 0.22),
              side: BorderSide(
                color: selected ? AppTheme.primary : AppTheme.divider,
              ),
              labelStyle: TextStyle(
                color: selected ? AppTheme.primary : AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              shape: const StadiumBorder(),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildJuzShortcutCards() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pintasan Cepat',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _juzGroups.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final group = _juzGroups[index];
                final selected = _selectedJuzGroup == group;
                final colors = _cardGradients[index % _cardGradients.length];

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedJuzGroup = group;
                    });
                  },
                  child: Container(
                    width: 156,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: selected
                            ? [AppTheme.primary, AppTheme.primaryDark]
                            : colors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: selected
                          ? Border.all(color: Colors.white, width: 1.5)
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(
                          index == 0
                              ? Icons.auto_stories_rounded
                              : index == 1
                              ? Icons.bolt_rounded
                              : Icons.star_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        Text(
                          group,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final surahCtrl = SurahController.instance;
    final audioCtrl = AudioController.instance;
    final prefsCtrl = PreferencesController.instance;

    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: Listenable.merge([surahCtrl, audioCtrl, prefsCtrl]),
        builder: (context, _) {
          final allSlots = surahCtrl.surahs;
          final surahCount = surahCtrl.surahCount;
          final fetchedCount = surahCtrl.fetchedCount;

          final quickPicks = _buildQuickPicks(allSlots, audioCtrl);
          final carouselSurahs = _buildCarouselSurahs(allSlots);
          final visibleSurahs = _resolveVisibleSurahs(surahCtrl);
          final lastRead = prefsCtrl.lastReadSurah;

          final bool isSemua = _selectedFilter == 'Semua';
          final bool isSurah = _selectedFilter == 'Surah';
          final bool isJuz = _selectedFilter == 'Juz';
          final bool isMurottal = _selectedFilter == 'Murottal';

          final bool isFilteredSubset =
              isJuz || (isSurah && _selectedSurahSubFilter != 'Semua');

          final String sectionTitle = isJuz
              ? _selectedJuzGroup
              : isMurottal
              ? 'Putar Murottal Al-Quran'
              : isSurah && _selectedSurahSubFilter != 'Semua'
              ? 'Surah $_selectedSurahSubFilter'
              : 'Semua Surah';

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildTopHeaderRow()),
              if (surahCtrl.hasError && surahCount == 0)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 48,
                            color: AppTheme.textSecondary,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Gagal memuat daftar surah',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: surahCtrl.fetchInitData,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.primary,
                              foregroundColor: Colors.black,
                            ),
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else ...[
                if (isSemua && lastRead != null)
                  SliverToBoxAdapter(
                    child: _LastReadCard(
                      surah: lastRead,
                      timeLabel: prefsCtrl.lastReadTimeLabel,
                    ),
                  ),
                if (isSemua)
                  const SliverToBoxAdapter(
                    child: _IbadahShortcutsSection(),
                  ),
                if (isSemua && quickPicks.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            mainAxisExtent: 56,
                          ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final surah = quickPicks[index];
                        final colors =
                            _cardGradients[index % _cardGradients.length];
                        final isPlayingThis =
                            audioCtrl.currentSurah?.id == surah.id &&
                            audioCtrl.isPlaying;
                        return _QuickPickCard(
                          surah: surah,
                          gradientColors: colors,
                          isPlayingThis: isPlayingThis,
                        );
                      }, childCount: quickPicks.length),
                    ),
                  ),
                if (isSemua && carouselSurahs.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 18, 16, 12),
                      child: Text(
                        'Pilihan untuk Anda',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 194,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: carouselSurahs.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (context, index) {
                          final surah = carouselSurahs[index];
                          final colors =
                              _cardGradients[index % _cardGradients.length];
                          return _FeaturedCarouselCard(
                            surah: surah,
                            gradientColors: colors,
                            isPlayingThis:
                                audioCtrl.currentSurah?.id == surah.id &&
                                audioCtrl.isPlaying,
                          );
                        },
                      ),
                    ),
                  ),
                ],
                if (isSurah)
                  SliverToBoxAdapter(child: _buildSurahSubFilterBar()),
                if (isJuz) SliverToBoxAdapter(child: _buildJuzShortcutCards()),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          sectionTitle,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (surahCount > 0)
                          Text(
                            isFilteredSubset
                                ? '${visibleSurahs.length} surah'
                                : '$fetchedCount/$surahCount',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final surah = visibleSurahs[index];
                      final isActiveSurah =
                          surah != null &&
                          audioCtrl.currentSurah?.id == surah.id &&
                          audioCtrl.hasTrack;
                      final isPlayingThis =
                          isActiveSurah && audioCtrl.isPlaying;

                      return _SurahTrackTile(
                        data: surah,
                        isPlayingThis: isPlayingThis,
                        murottalMode: isMurottal,
                        onQuickPlayTap: surah == null
                            ? null
                            : () {
                                if (isActiveSurah) {
                                  audioCtrl.togglePlayPause();
                                } else {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => AyatsPage(
                                        data: surah,
                                        autoPlay: true,
                                      ),
                                    ),
                                  );
                                }
                              },
                      );
                    },
                    childCount: isFilteredSubset
                        ? visibleSurahs.length
                        : surahCount,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 20)),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _QuickPickCard extends StatelessWidget {
  final SurahPrev surah;
  final List<Color> gradientColors;
  final bool isPlayingThis;

  const _QuickPickCard({
    required this.surah,
    required this.gradientColors,
    required this.isPlayingThis,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceElevated,
      borderRadius: BorderRadius.circular(5),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => AyatsPage(data: surah)),
          );
        },
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                '${surah.no}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  surah.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isPlayingThis
                        ? AppTheme.primary
                        : AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedCarouselCard extends StatelessWidget {
  final SurahPrev surah;
  final List<Color> gradientColors;
  final bool isPlayingThis;

  const _FeaturedCarouselCard({
    required this.surah,
    required this.gradientColors,
    required this.isPlayingThis,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => AyatsPage(data: surah)),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(12),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${surah.no}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Text(
                      surah.arabName,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              surah.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isPlayingThis ? AppTheme.primary : AppTheme.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              surah.subtitleText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SurahTrackTile extends StatelessWidget {
  final SurahPrev? data;
  final bool isPlayingThis;
  final bool murottalMode;
  final VoidCallback? onQuickPlayTap;

  const _SurahTrackTile({
    required this.data,
    required this.isPlayingThis,
    this.murottalMode = false,
    this.onQuickPlayTap,
  });

  @override
  Widget build(BuildContext context) {
    if (data == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Container(
          height: 62,
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 120,
                      height: 13,
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 160,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final surah = data!;
    return InkWell(
      onTap: () {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (context) => AyatsPage(data: surah)));
      },
      child: Container(
        color: isPlayingThis
            ? AppTheme.primary.withValues(alpha: 0.1)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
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
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surah.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isPlayingThis
                          ? AppTheme.primary
                          : AppTheme.textPrimary,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (isPlayingThis) ...[
                        const Icon(
                          Icons.graphic_eq_rounded,
                          size: 14,
                          color: AppTheme.primary,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          surah.subtitleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (murottalMode)
              IconButton(
                tooltip: isPlayingThis ? 'Jeda' : 'Putar ${surah.name}',
                onPressed: onQuickPlayTap,
                icon: Icon(
                  isPlayingThis
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_filled_rounded,
                  color: AppTheme.primary,
                  size: 32,
                ),
              )
            else
              Text(
                surah.arabName,
                style: TextStyle(
                  color: isPlayingThis
                      ? AppTheme.primary
                      : AppTheme.textPrimary,
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                ),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
          ],
        ),
      ),
    );
  }
}

class _LastReadCard extends StatelessWidget {
  final SurahPrev surah;
  final String timeLabel;

  const _LastReadCard({required this.surah, required this.timeLabel});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Material(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => AyatsPage(data: surah)),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryDark.withValues(alpha: 0.42),
                  AppTheme.surface,
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              border: Border.all(
                color: AppTheme.spotifyGreen.withValues(alpha: 0.35),
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: AppTheme.emeraldGradient,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${surah.no}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.history_rounded,
                            size: 13,
                            color: AppTheme.spotifyGreen,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            timeLabel.isNotEmpty
                                ? 'Terakhir Dibaca • $timeLabel'
                                : 'Terakhir Dibaca',
                            style: const TextStyle(
                              color: AppTheme.spotifyGreen,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        surah.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${surah.arabName} • ${surah.ayatCount} Ayat',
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
                const SizedBox(width: 8),
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.spotifyGreen,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.black,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IbadahShortcutsSection extends StatelessWidget {
  const _IbadahShortcutsSection();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Fitur Ibadah',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _IbadahShortcutCard(
                  icon: Icons.mosque_rounded,
                  title: 'Jadwal Shalat',
                  subtitle: 'Waktu Shalat',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const PrayerSchedulePage(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _IbadahShortcutCard(
                  icon: Icons.explore_rounded,
                  title: 'Arah Kiblat',
                  subtitle: 'Kompas Gyro',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const QiblaCompassPage(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _IbadahShortcutCard(
                  icon: Icons.menu_book_rounded,
                  title: 'Doa & Dzikir',
                  subtitle: 'Harian & Dzikir',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const DoaPage(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IbadahShortcutCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _IbadahShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceElevated,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.spotifyGreen.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: AppTheme.spotifyGreen,
                  size: 19,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
