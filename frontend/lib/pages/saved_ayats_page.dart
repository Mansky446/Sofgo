import 'package:flutter/material.dart';
import 'package:sofgo/controllers/saved_ayat_controller.dart';
import 'package:sofgo/controllers/surah_controller.dart';
import 'package:sofgo/models/surah_prev.dart';
import 'package:sofgo/pages/ayats_page.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/mini_player.dart';

/// Halaman daftar ayat yang disimpan (Bookmark) user.
class SavedAyatsPage extends StatefulWidget {
  const SavedAyatsPage({super.key});

  @override
  State<SavedAyatsPage> createState() => _SavedAyatsPageState();
}

class _SavedAyatsPageState extends State<SavedAyatsPage> {
  @override
  void initState() {
    super.initState();
    SurahController.instance.ensureLoaded();
    SavedAyatController.instance.fetchSavedAyats();
  }

  SurahPrev? _findSurah(int surahId) {
    final list = SurahController.instance.surahs;
    if (surahId >= 0 && surahId < list.length) {
      return list[surahId];
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final savedCtrl = SavedAyatController.instance;
    final surahCtrl = SurahController.instance;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: ListenableBuilder(
        listenable: Listenable.merge([savedCtrl, surahCtrl]),
        builder: (context, _) {
          final items = savedCtrl.savedAyats;

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 180,
                backgroundColor: AppTheme.background,
                surfaceTintColor: Colors.transparent,
                title: const Text(
                  'Ayat Disimpan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF5B21B6),
                          Color(0xFF065F46),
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
                            const Row(
                              children: [
                                Icon(
                                  Icons.favorite_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Ayat Disimpan',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${items.length} ayat tersimpan di penanda Anda',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (savedCtrl.isLoading && items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: AppTheme.primary),
                  ),
                )
              else if (items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bookmark_border_rounded,
                            size: 52,
                            color: AppTheme.textSecondary,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Belum ada ayat disimpan',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Tekan ikon bookmark pada ayat di halaman surah untuk menyimpannya ke sini.',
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
                      final item = items[index];
                      final surah = _findSurah(item.surahId);

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        onTap: surah == null
                            ? null
                            : () {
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
                            gradient: AppTheme.emeraldGradient,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            surah != null ? '${surah.no}' : '#',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        title: Text(
                          surah?.name ?? 'Surah #${item.surahId + 1}',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 15.5,
                          ),
                        ),
                        subtitle: Text(
                          'Ayat ${item.ayatNumber}${surah != null ? ' • ${surah.arabName}' : ''}',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Hapus dari simpanan',
                              onPressed: () async {
                                final ok = await savedCtrl.removeSavedAyat(
                                  item.surahId,
                                  item.ayatNumber,
                                );
                                if (!context.mounted) {
                                  return;
                                }
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'Ayat dihapus dari simpanan'
                                          : 'Gagal menghapus ayat',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.bookmark_remove_rounded,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            if (surah != null)
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppTheme.textSecondary,
                              ),
                          ],
                        ),
                      );
                    },
                    childCount: items.length,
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
