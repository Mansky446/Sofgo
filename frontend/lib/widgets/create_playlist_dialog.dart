import 'package:flutter/material.dart';
import 'package:sofgo/controllers/playlist_controller.dart';
import 'package:sofgo/models/playlist.dart';
import 'package:sofgo/services/auth_service.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/playlist_cover.dart';

/// Dialog reusable untuk membuat playlist baru beserta sampul preset/URL.
Future<Playlist?> showCreatePlaylistDialog(BuildContext context) {
  return showDialog<Playlist?>(
    context: context,
    builder: (dialogContext) => const _PlaylistFormDialog(),
  );
}

/// Dialog reusable untuk mengedit playlist yang sudah ada.
Future<Playlist?> showEditPlaylistDialog(
  BuildContext context,
  Playlist playlist,
) {
  return showDialog<Playlist?>(
    context: context,
    builder: (dialogContext) => _PlaylistFormDialog(existing: playlist),
  );
}

class _PlaylistFormDialog extends StatefulWidget {
  final Playlist? existing;

  const _PlaylistFormDialog({this.existing});

  @override
  State<_PlaylistFormDialog> createState() => _PlaylistFormDialogState();
}

class _PlaylistFormDialogState extends State<_PlaylistFormDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final TextEditingController _coverUrlController;
  String? _selectedPreset;
  String? _errorText;
  bool _isSubmitting = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _descController = TextEditingController(text: existing?.description ?? '');

    final existingCover = existing?.coverUrl?.trim();
    if (existingCover != null && existingCover.startsWith('preset:')) {
      _selectedPreset = existingCover;
      _coverUrlController = TextEditingController();
    } else {
      _selectedPreset =
          existingCover == null ? kPlaylistCoverPresets.first.value : null;
      _coverUrlController = TextEditingController(text: existingCover ?? '');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _coverUrlController.dispose();
    super.dispose();
  }

  String? get _effectiveCoverUrl {
    final customUrl = _coverUrlController.text.trim();
    if (customUrl.isNotEmpty) {
      return customUrl;
    }
    return _selectedPreset;
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorText = 'Nama playlist wajib diisi';
      });
      return;
    }
    if (name.length > 100) {
      setState(() {
        _errorText = 'Nama playlist maksimal 100 karakter';
      });
      return;
    }

    final cover = _effectiveCoverUrl;
    if (cover != null && cover.length > 500) {
      setState(() {
        _errorText = 'URL sampul maksimal 500 karakter';
      });
      return;
    }

    setState(() {
      _errorText = null;
      _isSubmitting = true;
    });

    try {
      final ctrl = PlaylistController.instance;
      final Playlist? result = _isEditing
          ? await ctrl.updatePlaylist(
              widget.existing!.id,
              name,
              description: _descController.text.trim(),
              coverUrl: cover,
            )
          : await ctrl.createPlaylist(
              name,
              description: _descController.text.trim(),
              coverUrl: cover,
            );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(result);
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorText = e.message;
        _isSubmitting = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorText = _isEditing
            ? 'Gagal memperbarui playlist'
            : 'Gagal membuat playlist';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceElevated,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        _isEditing ? 'Edit Playlist' : 'Buat Playlist Baru',
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: PlaylistCover(
                coverUrl: _effectiveCoverUrl,
                size: 76,
                borderRadius: 12,
                iconSize: 34,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameController,
              autofocus: !_isEditing,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                labelText: 'Nama Playlist',
                labelStyle: const TextStyle(color: AppTheme.textSecondary),
                hintText: 'Misal: Murottal Pagi',
                hintStyle: const TextStyle(color: AppTheme.textMuted),
                errorText: _errorText,
                filled: true,
                fillColor: AppTheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 2,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                labelText: 'Deskripsi (opsional)',
                labelStyle: const TextStyle(color: AppTheme.textSecondary),
                hintText: 'Catatan singkat playlist',
                hintStyle: const TextStyle(color: AppTheme.textMuted),
                filled: true,
                fillColor: AppTheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Pilih Sampul Tema Islami',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: kPlaylistCoverPresets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final preset = kPlaylistCoverPresets[index];
                  final isSelected = _coverUrlController.text.trim().isEmpty &&
                      _selectedPreset == preset.value;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedPreset = preset.value;
                        _coverUrlController.clear();
                      });
                    },
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: preset.colors,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: isSelected
                            ? Border.all(color: Colors.white, width: 2.2)
                            : null,
                      ),
                      child: Icon(preset.icon, color: Colors.white, size: 22),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _coverUrlController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                labelText: 'Atau URL Gambar Sampul (opsional)',
                labelStyle: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12.5,
                ),
                hintText: 'https://...',
                hintStyle: const TextStyle(color: AppTheme.textMuted),
                filled: true,
                fillColor: AppTheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text(
            'Batal',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.black,
            shape: const StadiumBorder(),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.black,
                  ),
                )
              : Text(
                  _isEditing ? 'Simpan' : 'Buat',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
        ),
      ],
    );
  }
}
