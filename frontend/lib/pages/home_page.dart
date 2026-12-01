import 'package:flutter/material.dart';
import 'package:sofgo/controllers/playlist_controller.dart';
import 'package:sofgo/controllers/saved_ayat_controller.dart';
import 'package:sofgo/models/login_session.dart';
import 'package:sofgo/pages/ayats_page.dart';
import 'package:sofgo/pages/login_page.dart';
import 'package:sofgo/pages/playlists_page.dart';
import 'package:sofgo/pages/saved_ayats_page.dart';
import 'package:sofgo/pages/search_page.dart';
import 'package:sofgo/pages/surahs_page.dart';
import 'package:sofgo/services/auth_service.dart';
import 'package:sofgo/theme/app_theme.dart';
import 'package:sofgo/widgets/create_playlist_dialog.dart';
import 'package:sofgo/widgets/mini_player.dart';
import 'package:sofgo/widgets/settings_bottom_sheet.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<StatefulWidget> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;
  LoginSession? loginSession;

  Future<void> _syncUserCollections() async {
    await Future.wait([
      PlaylistController.instance.fetchPlaylists(),
      SavedAyatController.instance.fetchSavedAyats(),
    ]);
  }

  Future<void> initSession() async {
    final stored = await AuthService.readStoredCredentials();
    if (stored == null) {
      return;
    }

    try {
      final session = await AuthService.getProfile(
        stored.userId,
        stored.sessionId,
      );
      await AuthService.saveSession(session);
      if (!mounted) {
        return;
      }
      setState(() {
        loginSession = session;
      });
      _syncUserCollections();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Terhubung sebagai ${session.displayName}"),
          duration: Durations.long3,
        ),
      );
    } on AuthException catch (e) {
      if (e.isUnauthorized) {
        await AuthService.clearStorage();
        PlaylistController.instance.clear();
        SavedAyatController.instance.clear();
        if (mounted) {
          setState(() {
            loginSession = null;
          });
        }
      }
    }
  }

  Future<void> changeLoginSession(LoginSession newLoginSession) async {
    await AuthService.saveSession(newLoginSession);
    loginSession = newLoginSession;
    if (mounted) {
      setState(() {});
    }
    _syncUserCollections();
  }

  Future<void> _logout() async {
    final session = loginSession;
    if (session != null) {
      await AuthService.logout(session.userId, session.sessionId);
    } else {
      await AuthService.clearStorage();
    }

    PlaylistController.instance.clear();
    SavedAyatController.instance.clear();

    if (!mounted) {
      return;
    }
    setState(() {
      loginSession = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Anda telah keluar dari akun")),
    );
  }

  void _openLoginPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => LoginPage(
          changeLoginSession: changeLoginSession,
        ),
      ),
    );
  }

  void _handleAvatarTap() {
    _openSettingsSheet();
  }

  void _openSettingsSheet() {
    showSettingsBottomSheet(
      context: context,
      loginSession: loginSession,
      onLoginTap: _openLoginPage,
      onLogoutAndRedirect: () async {
        await _logout();
        if (!mounted) {
          return;
        }
        _openLoginPage();
      },
    );
  }

  void _showCreateBottomSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.textMuted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                _CreateSheetOption(
                  icon: Icons.library_music_rounded,
                  title: 'Playlist',
                  subtitle: 'Buat playlist kumpulan surah atau murottal pilihan',
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    if (loginSession == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Silakan masuk terlebih dahulu untuk membuat playlist',
                          ),
                        ),
                      );
                      _openLoginPage();
                      return;
                    }
                    final created = await showCreatePlaylistDialog(context);
                    if (!mounted || created == null) {
                      return;
                    }
                    setState(() {
                      _index = 2;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Playlist "${created.name}" dibuat'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 6),
                _CreateSheetOption(
                  icon: Icons.bookmark_add_rounded,
                  title: 'Penanda Ayat',
                  subtitle: 'Lihat atau kelola daftar ayat yang disimpan',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const SavedAyatsPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    initSession();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: IndexedStack(
        index: _index,
        children: [
          SurahsPage(
            loginSession: loginSession,
            onLoginTap: _openLoginPage,
            onAvatarTap: _handleAvatarTap,
            onSettingsTap: _openSettingsSheet,
          ),
          SearchPage(
            loginSession: loginSession,
            onAvatarTap: _handleAvatarTap,
          ),
          PlaylistsPage(
            loginSession: loginSession,
            onAvatarTap: _handleAvatarTap,
            onOpenSearch: () {
              setState(() {
                _index = 1;
              });
            },
            onOpenCreateSheet: _showCreateBottomSheet,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.background.withValues(alpha: 0.96),
          border: const Border(
            top: BorderSide(color: AppTheme.divider, width: 0.5),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MiniPlayer(
              onOpenSurah: (surah) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => AyatsPage(data: surah),
                  ),
                );
              },
            ),
            BottomNavigationBar(
              currentIndex: _index,
              backgroundColor: Colors.transparent,
              elevation: 0,
              type: BottomNavigationBarType.fixed,
              selectedItemColor: Colors.white,
              unselectedItemColor: AppTheme.textSecondary,
              selectedFontSize: 10.5,
              unselectedFontSize: 10.5,
              onTap: (value) {
                if (value == 3) {
                  _showCreateBottomSheet();
                  return;
                }
                setState(() {
                  _index = value;
                });
              },
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home_filled),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.search),
                  activeIcon: Icon(Icons.search, size: 26),
                  label: 'Search',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.library_music_outlined),
                  activeIcon: Icon(Icons.library_music),
                  label: 'Koleksi',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.add),
                  activeIcon: Icon(Icons.add),
                  label: 'Buat',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateSheetOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CreateSheetOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF333333),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                color: AppTheme.textPrimary,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12.5,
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
}
