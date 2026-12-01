import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sofgo/controllers/playlist_controller.dart';
import 'package:sofgo/models/playlist.dart';
import 'package:sofgo/services/auth_service.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/playlist_cover.dart';

/// Dialog reusable untuk membuat playlist baru beserta sampul preset/galeri/URL.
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
  final ImagePicker _picker = ImagePicker();

  String? _selectedPreset;
  Uint8List? _pickedImageBytes;
  String? _pickedFileName;
  String? _errorText;
  bool _isSubmitting = false;
  bool _isUploadingCover = false;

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

  Future<void> _pickFromGallery() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (picked == null) {
        return;
      }
      final bytes = await picked.readAsBytes();
      if (!mounted) {
        return;
      }
      setState(() {
        _pickedImageBytes = bytes;
        _pickedFileName = picked.name.isNotEmpty ? picked.name : 'cover.jpg';
        _coverUrlController.clear();
        _errorText = null;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorText = 'Gagal membuka galeri gambar';
      });
    }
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

    String? cover = _effectiveCoverUrl;
    if (_pickedImageBytes == null && cover != null && cover.length > 500) {
      setState(() {
        _errorText = 'URL sampul maksimal 500 karakter';
      });
      return;
    }

    setState(() {
      _errorText = null;
      _isSubmitting = true;
      _isUploadingCover = _pickedImageBytes != null;
    });

    try {
      final ctrl = PlaylistController.instance;
      if (_pickedImageBytes != null) {
        cover = await ctrl.uploadCoverImage(
          _pickedImageBytes!,
          _pickedFileName ?? 'cover.jpg',
        );
      }

      if (!mounted) {
        return;
      }
      setState(() {
        _isUploadingCover = false;
      });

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
        _isUploadingCover = false;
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
        _isUploadingCover = false;
      });
    }
  }

  Widget _buildCoverPreview() {
    if (_pickedImageBytes != null) {
      return Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              _pickedImageBytes!,
              width: 84,
              height: 84,
              fit: BoxFit.cover,
            ),
          ),
          if (_isUploadingCover)
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppTheme.spotifyGreen,
                ),
              ),
            ),
        ],
      );
    }

    return PlaylistCover(
      coverUrl: _effectiveCoverUrl,
      size: 84,
      borderRadius: 12,
      iconSize: 36,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dialogWidth =
        (MediaQuery.sizeOf(context).width - 80).clamp(260.0, 380.0);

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
      content: SizedBox(
        width: dialogWidth,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: _buildCoverPreview()),
              if (_isUploadingCover) ...[
                const SizedBox(height: 6),
                const Center(
                  child: Text(
                    'Mengunggah gambar sampul...',
                    style: TextStyle(
                      color: AppTheme.spotifyGreen,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kPlaylistCoverPresets.map((preset) {
                  final isSelected = _pickedImageBytes == null &&
                      _coverUrlController.text.trim().isEmpty &&
                      _selectedPreset == preset.value;
                  return GestureDetector(
                    onTap: _isSubmitting
                        ? null
                        : () {
                            setState(() {
                              _pickedImageBytes = null;
                              _pickedFileName = null;
                              _selectedPreset = preset.value;
                              _coverUrlController.clear();
                            });
                          },
                    child: Container(
                      width: 48,
                      height: 48,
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
                }).toList(),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isSubmitting ? null : _pickFromGallery,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.spotifyGreen,
                    side: BorderSide(
                      color: AppTheme.spotifyGreen.withValues(alpha: 0.6),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.photo_library_rounded, size: 18),
                  label: Text(
                    _pickedImageBytes != null
                        ? 'Ganti Gambar dari Galeri'
                        : 'Pilih dari Galeri',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _coverUrlController,
                onChanged: (_) {
                  setState(() {
                    if (_coverUrlController.text.trim().isNotEmpty) {
                      _pickedImageBytes = null;
                      _pickedFileName = null;
                    }
                  });
                },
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
            backgroundColor: AppTheme.spotifyGreen,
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
