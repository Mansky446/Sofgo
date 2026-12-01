import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sofgo/pages/ayats_page.dart';
import 'package:sofgo/services/auth_service.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/mini_player.dart';

class _PrayerEntry {
  final String name;
  final String time;
  final IconData icon;
  final bool isMainPrayer;

  const _PrayerEntry({
    required this.name,
    required this.time,
    required this.icon,
    this.isMainPrayer = true,
  });
}

/// Halaman Jadwal Shalat menggunakan proxy resmi EQuran.id v2.
class PrayerSchedulePage extends StatefulWidget {
  const PrayerSchedulePage({super.key});

  @override
  State<PrayerSchedulePage> createState() => _PrayerSchedulePageState();
}

class _PrayerSchedulePageState extends State<PrayerSchedulePage> {
  static const String _keyProvinsi = 'shalat_provinsi';
  static const String _keyKabKota = 'shalat_kabkota';

  String _provinsi = 'DKI Jakarta';
  String _kabKota = 'Kota Jakarta';

  List<String> _provinsiList = [];
  List<String> _kabKotaList = [];
  Map<String, dynamic>? _todayJadwal;
  String? _dateLabel;

  bool _isLoading = true;
  String? _errorMessage;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _initPage();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _initPage() async {
    final prefs = await SharedPreferences.getInstance();
    final savedProv = prefs.getString(_keyProvinsi);
    final savedKota = prefs.getString(_keyKabKota);
    if (savedProv != null && savedProv.isNotEmpty) {
      _provinsi = savedProv;
    }
    if (savedKota != null && savedKota.isNotEmpty) {
      _kabKota = savedKota;
    }
    await _fetchSchedule();
  }

  Future<void> _fetchSchedule() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final now = DateTime.now();
    try {
      final res = await http.post(
        Uri.parse('${AuthService.baseUrl}/ibadah/shalat/jadwal'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'provinsi': _provinsi,
          'kabkota': _kabKota,
          'bulan': now.month,
          'tahun': now.year,
        }),
      );

      if (!mounted) {
        return;
      }

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>;
        final jadwalList = (data['jadwal'] as List<dynamic>)
            .cast<Map<String, dynamic>>();

        final todayItem = jadwalList.firstWhere(
          (item) => (item['tanggal'] as num?)?.toInt() == now.day,
          orElse: () => jadwalList.isNotEmpty ? jadwalList.first : {},
        );

        setState(() {
          _todayJadwal = todayItem;
          final hari = todayItem['hari']?.toString() ?? '';
          final tgl = todayItem['tanggal_lengkap']?.toString() ??
              '${now.day}/${now.month}/${now.year}';
          _dateLabel = hari.isNotEmpty ? '$hari, $tgl' : tgl;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Gagal mengambil jadwal shalat';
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

  Future<void> _openLocationPicker() async {
    if (_provinsiList.isEmpty) {
      try {
        final res = await http.get(
          Uri.parse('${AuthService.baseUrl}/ibadah/shalat/provinsi'),
        );
        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          _provinsiList = (decoded['data'] as List<dynamic>)
              .map((e) => e.toString())
              .toList();
        }
      } catch (_) {}
    }

    if (!mounted) {
      return;
    }

    if (_provinsiList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memuat daftar provinsi')),
      );
      return;
    }

    String tempProv = _provinsiList.contains(_provinsi)
        ? _provinsi
        : _provinsiList.first;
    String tempKota = _kabKota;
    bool loadingKota = true;

    Future<void> loadKota(
      String prov,
      void Function(VoidCallback) setModalState,
    ) async {
      setModalState(() {
        loadingKota = true;
      });
      try {
        final res = await http.post(
          Uri.parse('${AuthService.baseUrl}/ibadah/shalat/kabkota'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'provinsi': prov}),
        );
        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          final list = (decoded['data'] as List<dynamic>)
              .map((e) => e.toString())
              .toList();
          setModalState(() {
            _kabKotaList = list;
            if (!list.contains(tempKota) && list.isNotEmpty) {
              tempKota = list.first;
            }
            loadingKota = false;
          });
          return;
        }
      } catch (_) {}
      setModalState(() {
        loadingKota = false;
      });
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        bool initialized = false;
        return StatefulBuilder(
          builder: (context, setModalState) {
            if (!initialized) {
              initialized = true;
              loadKota(tempProv, setModalState);
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                    const Text(
                      'Pilih Lokasi Shalat',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Provinsi',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: tempProv,
                          isExpanded: true,
                          dropdownColor: AppTheme.surfaceElevated,
                          style: const TextStyle(color: AppTheme.textPrimary),
                          items: _provinsiList
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(p),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            tempProv = val;
                            loadKota(val, setModalState);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Kabupaten / Kota',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: loadingKota
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 14),
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.spotifyGreen,
                                  ),
                                ),
                              ),
                            )
                          : DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _kabKotaList.contains(tempKota)
                                    ? tempKota
                                    : (_kabKotaList.isNotEmpty
                                        ? _kabKotaList.first
                                        : null),
                                isExpanded: true,
                                dropdownColor: AppTheme.surfaceElevated,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                ),
                                items: _kabKotaList
                                    .map(
                                      (k) => DropdownMenuItem(
                                        value: k,
                                        child: Text(k),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val == null) return;
                                  setModalState(() {
                                    tempKota = val;
                                  });
                                },
                              ),
                            ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: loadingKota
                            ? null
                            : () async {
                                Navigator.of(sheetContext).pop();
                                _provinsi = tempProv;
                                _kabKota = tempKota;
                                final prefs =
                                    await SharedPreferences.getInstance();
                                await prefs.setString(_keyProvinsi, _provinsi);
                                await prefs.setString(_keyKabKota, _kabKota);
                                _fetchSchedule();
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.spotifyGreen,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Simpan Lokasi',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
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

  List<_PrayerEntry> _buildEntries() {
    final j = _todayJadwal;
    if (j == null) {
      return const [];
    }
    return [
      if (j['imsak'] != null)
        _PrayerEntry(
          name: 'Imsak',
          time: j['imsak'].toString(),
          icon: Icons.dark_mode_outlined,
          isMainPrayer: false,
        ),
      _PrayerEntry(
        name: 'Subuh',
        time: j['subuh']?.toString() ?? '--:--',
        icon: Icons.wb_twilight_rounded,
      ),
      if (j['terbit'] != null)
        _PrayerEntry(
          name: 'Terbit',
          time: j['terbit'].toString(),
          icon: Icons.wb_sunny_outlined,
          isMainPrayer: false,
        ),
      _PrayerEntry(
        name: 'Dzuhur',
        time: j['dzuhur']?.toString() ?? '--:--',
        icon: Icons.light_mode_rounded,
      ),
      _PrayerEntry(
        name: 'Ashar',
        time: j['ashar']?.toString() ?? '--:--',
        icon: Icons.sunny_snowing,
      ),
      _PrayerEntry(
        name: 'Maghrib',
        time: j['maghrib']?.toString() ?? '--:--',
        icon: Icons.nights_stay_outlined,
      ),
      _PrayerEntry(
        name: 'Isya',
        time: j['isya']?.toString() ?? '--:--',
        icon: Icons.bedtime_rounded,
      ),
    ];
  }

  ({String name, String time, Duration remaining})? _findNextPrayer(
    List<_PrayerEntry> entries,
  ) {
    final now = DateTime.now();
    for (final entry in entries) {
      if (!entry.isMainPrayer) continue;
      final parts = entry.time.split(':');
      if (parts.length < 2) continue;
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null) continue;
      final target = DateTime(now.year, now.month, now.day, h, m);
      if (target.isAfter(now)) {
        return (
          name: entry.name,
          time: entry.time,
          remaining: target.difference(now),
        );
      }
    }

    // Jika semua waktu hari ini sudah lewat, highlight Subuh besok
    final subuh = entries.where((e) => e.name == 'Subuh').firstOrNull;
    if (subuh != null) {
      final parts = subuh.time.split(':');
      if (parts.length >= 2) {
        final h = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (h != null && m != null) {
          final tomorrow = DateTime(now.year, now.month, now.day + 1, h, m);
          return (
            name: subuh.name,
            time: subuh.time,
            remaining: tomorrow.difference(now),
          );
        }
      }
    }
    return null;
  }

  String _formatCountdown(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60);
    final secs = d.inSeconds.remainder(60);
    return '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final entries = _buildEntries();
    final nextPrayer = _findNextPrayer(entries);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 220,
            backgroundColor: AppTheme.background,
            surfaceTintColor: Colors.transparent,
            title: const Text(
              'Jadwal Shalat',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            actions: [
              TextButton.icon(
                onPressed: _openLocationPicker,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.spotifyGreen,
                ),
                icon: const Icon(Icons.location_on_outlined, size: 18),
                label: const Text(
                  'Ubah Kota',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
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
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              color: AppTheme.spotifyGreen,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '$_kabKota, $_provinsi',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _kabKota,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        if (_dateLabel != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            _dateLabel!,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                        if (nextPrayer != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.spotifyGreen.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppTheme.spotifyGreen.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  color: AppTheme.spotifyGreen,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Berikutnya: ${nextPrayer.name} (${nextPrayer.time}) • -${_formatCountdown(nextPrayer.remaining)}',
                                  style: const TextStyle(
                                    color: AppTheme.spotifyGreen,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_isLoading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.spotifyGreen),
              ),
            )
          else if (_errorMessage != null)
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
                    const SizedBox(height: 10),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _fetchSchedule,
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
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final entry = entries[index];
                    final isNext = nextPrayer?.name == entry.name;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: isNext
                              ? AppTheme.spotifyGreen.withValues(alpha: 0.14)
                              : AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isNext
                                ? AppTheme.spotifyGreen
                                : AppTheme.divider,
                            width: isNext ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isNext
                                    ? AppTheme.spotifyGreen
                                    : AppTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                entry.icon,
                                color: isNext
                                    ? Colors.black
                                    : AppTheme.textSecondary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.name,
                                    style: TextStyle(
                                      color: isNext
                                          ? AppTheme.spotifyGreen
                                          : AppTheme.textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (isNext)
                                    const Text(
                                      'Waktu shalat terdekat',
                                      style: TextStyle(
                                        color: AppTheme.spotifyGreen,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              entry.time,
                              style: TextStyle(
                                color: isNext
                                    ? AppTheme.spotifyGreen
                                    : AppTheme.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: entries.length,
                ),
              ),
            ),
        ],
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
