import 'package:flutter/material.dart';
import 'package:sofgo/theme/app_theme.dart';

class PlaylistCoverPreset {
  final String key;
  final String label;
  final List<Color> colors;
  final IconData icon;

  const PlaylistCoverPreset({
    required this.key,
    required this.label,
    required this.colors,
    required this.icon,
  });

  String get value => 'preset:$key';
}

const List<PlaylistCoverPreset> kPlaylistCoverPresets = [
  PlaylistCoverPreset(
    key: 'emerald',
    label: 'Emerald',
    colors: [Color(0xFF10B981), Color(0xFF047857)],
    icon: Icons.library_music_rounded,
  ),
  PlaylistCoverPreset(
    key: 'makkah',
    label: 'Masjid',
    colors: [Color(0xFF0D9488), Color(0xFF134E4A)],
    icon: Icons.mosque_rounded,
  ),
  PlaylistCoverPreset(
    key: 'night',
    label: 'Tahajud',
    colors: [Color(0xFF4F46E5), Color(0xFF1E1B4B)],
    icon: Icons.nights_stay_rounded,
  ),
  PlaylistCoverPreset(
    key: 'quran',
    label: 'Tilawah',
    colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)],
    icon: Icons.menu_book_rounded,
  ),
  PlaylistCoverPreset(
    key: 'sunset',
    label: 'Senja',
    colors: [Color(0xFFD97706), Color(0xFF78350F)],
    icon: Icons.wb_twilight_rounded,
  ),
  PlaylistCoverPreset(
    key: 'rose',
    label: 'Pilihan',
    colors: [Color(0xFFE11D48), Color(0xFF881337)],
    icon: Icons.favorite_rounded,
  ),
];

/// Widget sampul playlist: mendukung preset tematik Islami, URL gambar, & fallback aman.
class PlaylistCover extends StatelessWidget {
  final String? coverUrl;
  final double? size;
  final double borderRadius;
  final double iconSize;

  const PlaylistCover({
    super.key,
    required this.coverUrl,
    this.size,
    this.borderRadius = 6,
    this.iconSize = 28,
  });

  PlaylistCoverPreset? _matchPreset(String value) {
    if (!value.startsWith('preset:')) {
      return null;
    }
    final key = value.substring('preset:'.length);
    for (final preset in kPlaylistCoverPresets) {
      if (preset.key == key) {
        return preset;
      }
    }
    return null;
  }

  Widget _buildGradientBox(List<Color> colors, IconData icon) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        color: Colors.white,
        size: iconSize,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = coverUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return _buildGradientBox(
        [AppTheme.primary, AppTheme.primaryDark],
        Icons.library_music_rounded,
      );
    }

    final preset = _matchPreset(trimmed);
    if (preset != null) {
      return _buildGradientBox(preset.colors, preset.icon);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: size,
        height: size,
        child: Image.network(
          trimmed,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildGradientBox(
            [AppTheme.primary, AppTheme.primaryDark],
            Icons.library_music_rounded,
          ),
          loadingBuilder: (context, child, progress) {
            if (progress == null) {
              return child;
            }
            return _buildGradientBox(
              [AppTheme.surfaceElevated, AppTheme.surface],
              Icons.image_outlined,
            );
          },
        ),
      ),
    );
  }
}
