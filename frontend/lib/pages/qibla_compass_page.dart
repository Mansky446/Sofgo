import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sofgo/pages/ayats_page.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/mini_player.dart';

/// Halaman Kompas Arah Kiblat dengan perhitungan trigonometri bola & fallback Web.
class QiblaCompassPage extends StatefulWidget {
  const QiblaCompassPage({super.key});

  @override
  State<QiblaCompassPage> createState() => _QiblaCompassPageState();
}

class _QiblaCompassPageState extends State<QiblaCompassPage> {
  static const double _kaabaLat = 21.422487;
  static const double _kaabaLng = 39.826206;

  // Fallback Jakarta
  double _userLat = -6.2088;
  double _userLng = 106.8456;
  String _locationLabel = 'Jakarta (Default)';

  double _heading = 0.0;
  bool _isSimulationMode = kIsWeb;
  String? _locationNotice;
  StreamSubscription<CompassEvent>? _compassSub;

  @override
  void initState() {
    super.initState();
    _initLocation();
    _initCompass();
  }

  @override
  void dispose() {
    _compassSub?.cancel();
    super.dispose();
  }

  Future<void> _initLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!kIsWeb && mounted) {
          setState(() {
            _locationNotice =
                'Layanan GPS nonaktif. Menggunakan koordinat default Jakarta.';
          });
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!kIsWeb && mounted) {
          setState(() {
            _locationNotice = permission == LocationPermission.deniedForever
                ? 'Izin lokasi ditolak permanen. Aktifkan di Pengaturan HP.'
                : 'Izin lokasi ditolak. Menggunakan koordinat default Jakarta.';
          });
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 6),
        ),
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _userLat = pos.latitude;
        _userLng = pos.longitude;
        _locationNotice = null;
        _locationLabel =
            'GPS (${pos.latitude.toStringAsFixed(3)}, ${pos.longitude.toStringAsFixed(3)})';
      });
    } catch (_) {
      if (!kIsWeb && mounted) {
        setState(() {
          _locationNotice =
              'Gagal membaca GPS. Menggunakan koordinat default Jakarta.';
        });
      }
    }
  }

  void _initCompass() {
    if (kIsWeb) {
      setState(() {
        _isSimulationMode = true;
      });
      return;
    }

    try {
      final stream = FlutterCompass.events;
      if (stream == null) {
        setState(() {
          _isSimulationMode = true;
        });
        return;
      }

      _compassSub = stream.listen(
        (event) {
          final h = event.heading;
          if (h == null) {
            if (!_isSimulationMode && mounted) {
              setState(() {
                _isSimulationMode = true;
              });
            }
            return;
          }
          if (mounted) {
            setState(() {
              _isSimulationMode = false;
              _heading = (h + 360) % 360;
            });
          }
        },
        onError: (_) {
          if (mounted) {
            setState(() {
              _isSimulationMode = true;
            });
          }
        },
      );
    } catch (_) {
      setState(() {
        _isSimulationMode = true;
      });
    }
  }

  /// Menghitung sudut bearing Kiblat (0°–360° dari Utara searah jarum jam).
  double _calculateQiblaBearing() {
    const double rad = math.pi / 180.0;
    final phi1 = _userLat * rad;
    final phi2 = _kaabaLat * rad;
    final deltaLambda = (_kaabaLng - _userLng) * rad;

    final y = math.sin(deltaLambda);
    final x =
        math.cos(phi1) * math.tan(phi2) - math.sin(phi1) * math.cos(deltaLambda);

    final bearingDeg = math.atan2(y, x) * 180.0 / math.pi;
    return (bearingDeg + 360.0) % 360.0;
  }

  /// Menghitung jarak ke Ka'bah Makkah dalam kilometer (rumus Haversine).
  double _calculateDistanceKm() {
    const double earthRadiusKm = 6371.0;
    const double rad = math.pi / 180.0;
    final dLat = (_kaabaLat - _userLat) * rad;
    final dLng = (_kaabaLng - _userLng) * rad;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_userLat * rad) *
            math.cos(_kaabaLat * rad) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  String _compassDirectionLabel(double deg) {
    const dirs = [
      'Utara',
      'Timur Laut',
      'Timur',
      'Tenggara',
      'Selatan',
      'Barat Daya',
      'Barat',
      'Barat Laut',
    ];
    final idx = ((deg + 22.5) ~/ 45) % 8;
    return dirs[idx];
  }

  @override
  Widget build(BuildContext context) {
    final qiblaBearing = _calculateQiblaBearing();
    final distanceKm = _calculateDistanceKm();

    // Selisih sudut terpendek antara heading perangkat dan bearing Kiblat
    double diff = (qiblaBearing - _heading + 360) % 360;
    if (diff > 180) diff = 360 - diff;
    final bool isAligned = diff <= 5.0;

    final double dialTurns = -_heading / 360.0;
    final double needleTurns = (qiblaBearing - _heading) / 360.0;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: const Text(
          'Arah Kiblat',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Perbarui GPS',
            onPressed: _initLocation,
            icon: const Icon(Icons.my_location_rounded),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          children: [
            if (_isSimulationMode)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.45),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.sensors_off_rounded,
                      color: Colors.amber,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Mode Simulasi (Sensor tidak tersedia di browser)',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_locationNotice != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.error.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_off_rounded,
                      color: AppTheme.error,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _locationNotice!,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isAligned
                    ? AppTheme.spotifyGreen.withValues(alpha: 0.16)
                    : AppTheme.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isAligned ? AppTheme.spotifyGreen : AppTheme.divider,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isAligned
                        ? Icons.check_circle_rounded
                        : Icons.explore_rounded,
                    color: isAligned
                        ? AppTheme.spotifyGreen
                        : AppTheme.textSecondary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isAligned
                        ? 'Sudah Menghadap Kiblat'
                        : 'Putar ke arah ${qiblaBearing.toStringAsFixed(1)}° (${_compassDirectionLabel(qiblaBearing)})',
                    style: TextStyle(
                      color: isAligned
                          ? AppTheme.spotifyGreen
                          : AppTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: 280,
              height: 280,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedRotation(
                    turns: dialTurns,
                    duration: const Duration(milliseconds: 180),
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.surface,
                        border: Border.all(
                          color: isAligned
                              ? AppTheme.spotifyGreen
                              : AppTheme.divider,
                          width: isAligned ? 3 : 2,
                        ),
                        boxShadow: [
                          if (isAligned)
                            BoxShadow(
                              color:
                                  AppTheme.spotifyGreen.withValues(alpha: 0.28),
                              blurRadius: 28,
                            ),
                        ],
                      ),
                      child: CustomPaint(
                        painter: _CompassDialPainter(),
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: needleTurns,
                    duration: const Duration(milliseconds: 180),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isAligned
                                ? AppTheme.spotifyGreen
                                : AppTheme.surfaceElevated,
                            border: Border.all(
                              color: isAligned
                                  ? Colors.white
                                  : AppTheme.spotifyGreen,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.mosque_rounded,
                            color: isAligned
                                ? Colors.black
                                : AppTheme.spotifyGreen,
                            size: 26,
                          ),
                        ),
                        Container(
                          width: 4,
                          height: 62,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                isAligned
                                    ? AppTheme.spotifyGreen
                                    : AppTheme.primary,
                                Colors.transparent,
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 70),
                      ],
                    ),
                  ),
                  Container(
                    width: 14,
                    height: 14,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (_isSimulationMode) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.divider),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Simulasi Arah Perangkat',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${_heading.round()}°',
                          style: const TextStyle(
                            color: AppTheme.spotifyGreen,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppTheme.spotifyGreen,
                        inactiveTrackColor: AppTheme.surfaceHighlight,
                        thumbColor: Colors.white,
                      ),
                      child: Slider(
                        value: _heading,
                        min: 0,
                        max: 360,
                        onChanged: (value) {
                          setState(() {
                            _heading = value;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              children: [
                Expanded(
                  child: _InfoTile(
                    label: 'Derajat Kiblat',
                    value: '${qiblaBearing.toStringAsFixed(1)}°',
                    subtitle: _compassDirectionLabel(qiblaBearing),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _InfoTile(
                    label: 'Jarak ke Makkah',
                    value: '${distanceKm.round()} km',
                    subtitle: _locationLabel,
                  ),
                ),
              ],
            ),
          ],
        ),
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

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;

  const _InfoTile({
    required this.label,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.spotifyGreen,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompassDialPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final tickPaint = Paint()
      ..color = AppTheme.textMuted
      ..strokeWidth = 1.5;

    final majorPaint = Paint()
      ..color = AppTheme.textPrimary
      ..strokeWidth = 2.2;

    for (int i = 0; i < 36; i++) {
      final angle = i * 10 * math.pi / 180;
      final isMajor = i % 9 == 0;
      final outer = Offset(
        center.dx + (radius - 8) * math.sin(angle),
        center.dy - (radius - 8) * math.cos(angle),
      );
      final inner = Offset(
        center.dx + (radius - (isMajor ? 22 : 14)) * math.sin(angle),
        center.dy - (radius - (isMajor ? 22 : 14)) * math.cos(angle),
      );
      canvas.drawLine(inner, outer, isMajor ? majorPaint : tickPaint);
    }

    const labels = [
      (0.0, 'U', AppTheme.spotifyGreen),
      (90.0, 'T', AppTheme.textSecondary),
      (180.0, 'S', AppTheme.textSecondary),
      (270.0, 'B', AppTheme.textSecondary),
    ];

    for (final item in labels) {
      final angle = item.$1 * math.pi / 180;
      final tp = TextPainter(
        text: TextSpan(
          text: item.$2,
          style: TextStyle(
            color: item.$3,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final pos = Offset(
        center.dx + (radius - 38) * math.sin(angle) - tp.width / 2,
        center.dy - (radius - 38) * math.cos(angle) - tp.height / 2,
      );
      tp.paint(canvas, pos);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
