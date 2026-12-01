import 'package:flutter/material.dart';
import 'package:sofgo/theme/app_theme.dart';

/// Avatar user reusable dengan penanganan URL gambar dan fallback gradien inisial.
class UserAvatar extends StatelessWidget {
  final String? name;
  final String? avatarUrl;
  final double radius;

  const UserAvatar({
    super.key,
    this.name,
    this.avatarUrl,
    this.radius = 20,
  });

  String _extractInitials() {
    final trimmed = (name ?? '').trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  Widget _buildFallback() {
    final initials = _extractInitials();
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppTheme.emeraldGradient,
      ),
      alignment: Alignment.center,
      child: initials.isNotEmpty
          ? Text(
              initials,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: radius * 0.72,
                letterSpacing: 0.4,
              ),
            )
          : Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: radius * 1.1,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = avatarUrl?.trim();
    if (url == null || url.isEmpty) {
      return _buildFallback();
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.surfaceElevated,
      child: ClipOval(
        child: Image.network(
          url,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildFallback(),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) {
              return child;
            }
            return _buildFallback();
          },
        ),
      ),
    );
  }
}
