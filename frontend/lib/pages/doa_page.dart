import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sofgo/controllers/preferences_controller.dart';
import 'package:sofgo/pages/ayats_page.dart';
import 'package:sofgo/services/auth_service.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/mini_player.dart';

class _DoaItem {
  final int id;
  final String grup;
  final String nama;
  final String ar;
  final String tr;
  final String idn;

  const _DoaItem({
    required this.id,
    required this.grup,
    required this.nama,
    required this.ar,
    required this.tr,
    required this.idn,
  });

  factory _DoaItem.fromJson(Map<String, dynamic> json) {
    return _DoaItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      grup: json['grup']?.toString() ?? 'Umum',
      nama: json['nama']?.toString() ?? '',
      ar: json['ar']?.toString() ?? '',
      tr: json['tr']?.toString() ?? '',
      idn: json['idn']?.toString() ?? '',
    );
  }
}

/// Halaman Doa & Dzikir menggunakan proxy EQuran.id bergaya Spotify Dark Emerald.
class DoaPage extends StatefulWidget {
  const DoaPage({super.key});

  @override
  State<DoaPage> createState() => _DoaPageState();
}

class _DoaPageState extends State<DoaPage> {
  final TextEditingController _searchController = TextEditingController();
  List<_DoaItem> _allDoa = [];
  List<String> _groups = ['Semua'];
  String _selectedGroup = 'Semua';
  String _query = '';
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchDoa();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchDoa() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await http.get(
        Uri.parse('${AuthService.baseUrl}/ibadah/doa'),
      );
      if (!mounted) {
        return;
      }

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final rawList = decoded['data'] as List<dynamic>;
        final items = rawList
            .map((e) => _DoaItem.fromJson(e as Map<String, dynamic>))
            .toList();
        final groupSet = <String>{'Semua'};
        for (final item in items) {
          if (item.grup.trim().isNotEmpty) {
            groupSet.add(item.grup.trim());
          }
        }
        setState(() {
          _allDoa = items;
          _groups = groupSet.toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Gagal memuat doa & dzikir';
          _isLoading = false;
        });
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Tidak dapat terhubung ke server';
        _isLoading = false;
      });
    }
  }

  void _showDoaDetailSheet(_DoaItem doa) {
    final prefsCtrl = PreferencesController.instance;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: prefsCtrl,
          builder: (context, _) {
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              builder: (context, scrollController) {
                return ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.spotifyGreen.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        doa.grup,
                        style: const TextStyle(
                          color: AppTheme.spotifyGreen,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      doa.nama,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.divider),
                      ),
                      child: Text(
                        doa.ar,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: prefsCtrl.arabicFontSize,
                          fontFamily: prefsCtrl.resolvedArabicFontFamily,
                          height: 1.9,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (doa.tr.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Transliterasi',
                        style: TextStyle(
                          color: AppTheme.spotifyGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        doa.tr,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                          height: 1.5,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'Terjemahan',
                      style: TextStyle(
                        color: AppTheme.spotifyGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      doa.idn,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                        height: 1.55,
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefsCtrl = PreferencesController.instance;
    final trimmed = _query.trim().toLowerCase();

    final filtered = _allDoa.where((d) {
      final groupMatch =
          _selectedGroup == 'Semua' || d.grup == _selectedGroup;
      if (!groupMatch) return false;
      if (trimmed.isEmpty) return true;
      return d.nama.toLowerCase().contains(trimmed) ||
          d.grup.toLowerCase().contains(trimmed) ||
          d.idn.toLowerCase().contains(trimmed);
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: ListenableBuilder(
        listenable: prefsCtrl,
        builder: (context, _) {
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 165,
                backgroundColor: AppTheme.background,
                surfaceTintColor: Colors.transparent,
                title: const Text(
                  'Doa & Dzikir',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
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
                        padding: const EdgeInsets.fromLTRB(20, 48, 20, 14),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Doa & Dzikir Harian',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_allDoa.length} bacaan doa dari EQuran.id',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) {
                      setState(() {
                        _query = v;
                      });
                    },
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Cari judul doa atau dzikir...',
                      hintStyle: const TextStyle(color: AppTheme.textSecondary),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppTheme.textSecondary,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _query = '';
                                });
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AppTheme.textSecondary,
                                size: 20,
                              ),
                            )
                          : null,
                      filled: true,
                      fillColor: AppTheme.surfaceElevated,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              if (_groups.length > 1)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _groups.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final g = _groups[index];
                        final selected = g == _selectedGroup;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedGroup = g;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.spotifyGreen
                                  : AppTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              g,
                              style: TextStyle(
                                color: selected ? Colors.black : Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              if (_isLoading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.spotifyGreen,
                    ),
                  ),
                )
              else if (_errorMessage != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _errorMessage!,
                          style: const TextStyle(color: AppTheme.textPrimary),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _fetchDoa,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.spotifyGreen,
                            foregroundColor: Colors.black,
                          ),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (filtered.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      'Doa tidak ditemukan',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final doa = filtered[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Material(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _showDoaDetailSheet(doa),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            doa.nama,
                                            style: const TextStyle(
                                              color: AppTheme.textPrimary,
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      doa.grup,
                                      style: const TextStyle(
                                        color: AppTheme.spotifyGreen,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      doa.ar,
                                      textDirection: TextDirection.rtl,
                                      textAlign: TextAlign.right,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize:
                                            prefsCtrl.arabicFontSize * 0.88,
                                        fontFamily:
                                            prefsCtrl.resolvedArabicFontFamily,
                                        height: 1.75,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      doa.idn,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 12.5,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      childCount: filtered.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: MiniPlayer(
          onOpenSurah: (surah) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => AyatsPage(data: surah)),
            );
          },
        ),
      ),
    );
  }
}
