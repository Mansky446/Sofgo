import 'package:flutter/material.dart';
import 'package:sofgo/controllers/preferences_controller.dart';
import 'package:sofgo/models/login_session.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/user_avatar.dart';

/// Sheet Settings minimalis: Info akun, pengaturan Font Arab + tombol Terapkan, dan Logout.
Future<void> showSettingsBottomSheet({
  required BuildContext context,
  required LoginSession? loginSession,
  required VoidCallback onLoginTap,
  required Future<void> Function() onLogoutAndRedirect,
}) {
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return _SettingsSheetBody(
        loginSession: loginSession,
        messenger: messenger,
        onLoginTap: onLoginTap,
        onLogoutAndRedirect: onLogoutAndRedirect,
      );
    },
  );
}

class _SettingsSheetBody extends StatefulWidget {
  final LoginSession? loginSession;
  final ScaffoldMessengerState messenger;
  final VoidCallback onLoginTap;
  final Future<void> Function() onLogoutAndRedirect;

  const _SettingsSheetBody({
    required this.loginSession,
    required this.messenger,
    required this.onLoginTap,
    required this.onLogoutAndRedirect,
  });

  @override
  State<_SettingsSheetBody> createState() => _SettingsSheetBodyState();
}

class _SettingsSheetBodyState extends State<_SettingsSheetBody> {
  late double _draftFontSize;
  late ArabicFontStyleOption _draftFontStyle;
  bool _isSavingFont = false;

  @override
  void initState() {
    super.initState();
    final prefsCtrl = PreferencesController.instance;
    _draftFontSize = prefsCtrl.arabicFontSize;
    _draftFontStyle = prefsCtrl.arabicFontStyle;
  }

  String? get _draftFontFamily {
    switch (_draftFontStyle) {
      case ArabicFontStyleOption.systemDefault:
        return null;
      case ArabicFontStyleOption.serif:
        return 'serif';
      case ArabicFontStyleOption.sans:
        return 'sans-serif';
    }
  }

  Future<void> _applyFontSettings() async {
    setState(() {
      _isSavingFont = true;
    });

    final prefsCtrl = PreferencesController.instance;
    await prefsCtrl.setArabicFontSize(_draftFontSize);
    await prefsCtrl.setArabicFontStyle(_draftFontStyle);

    if (!mounted) {
      return;
    }
    setState(() {
      _isSavingFont = false;
    });
    Navigator.of(context).pop();
    widget.messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Ukuran font Arab ${_draftFontSize.round()} pt (${_draftFontStyle.label}) diterapkan',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loginSession = widget.loginSession;

    return SafeArea(
      child: SingleChildScrollView(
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
              'Pengaturan',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  UserAvatar(
                    name: loginSession?.avatarSeedName,
                    avatarUrl: loginSession?.avatarUrl,
                    radius: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: loginSession != null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                loginSession.name != null &&
                                        loginSession.name!.trim().isNotEmpty
                                    ? loginSession.name!.trim()
                                    : 'Sahabat Sofgo',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                loginSession.email ??
                                    'ID Pengguna #${loginSession.id}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          )
                        : const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mode Tamu',
                                style: TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Masuk untuk menyinkronkan playlist & penanda',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                  ),
                  if (loginSession == null) ...[
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onLoginTap();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.spotifyGreen,
                        foregroundColor: Colors.black,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Masuk',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Ukuran Font Arab',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${_draftFontSize.round()} pt',
                  style: const TextStyle(
                    color: AppTheme.spotifyGreen,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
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
                value: _draftFontSize,
                min: 20,
                max: 36,
                divisions: 16,
                onChanged: (value) {
                  setState(() {
                    _draftFontSize = value;
                  });
                },
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.divider),
              ),
              child: Text(
                'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ',
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: _draftFontSize,
                  fontFamily: _draftFontFamily,
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Gaya Font Arab',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: ArabicFontStyleOption.values.map((option) {
                final selected = option == _draftFontStyle;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Center(child: Text(option.label)),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          _draftFontStyle = option;
                        });
                      },
                      showCheckmark: false,
                      backgroundColor: AppTheme.surfaceElevated,
                      selectedColor: AppTheme.spotifyGreen,
                      labelStyle: TextStyle(
                        color: selected ? Colors.black : Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isSavingFont ? null : _applyFontSettings,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.spotifyGreen,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: const StadiumBorder(),
                ),
                icon: _isSavingFont
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black,
                        ),
                      )
                    : const Icon(Icons.check_rounded, size: 20),
                label: const Text(
                  'Simpan Ukuran Font',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (loginSession != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await widget.onLogoutAndRedirect();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE11D48),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(
                    'Keluar (Logout)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
