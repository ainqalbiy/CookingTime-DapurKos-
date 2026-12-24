import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/auth_provider.dart';
import '../state/favorite_provider.dart';
import '../state/navigation_provider.dart';
import '../state/notification_provider.dart';
import '../state/notes_provider.dart';
import '../state/theme_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/category_item.dart';
import '../widgets/edit_profile_dialog.dart';
import '../widgets/feedback_sheet.dart';
import '../widgets/pill_button.dart';
import '../widgets/profile_photo.dart';
import '../widgets/sync_tile.dart';
import 'my_notes_page.dart';
import 'notifications_page.dart';

/// Halaman profil: panel putih di atas latar pastel berisi avatar, statistik,
/// menu, pilihan tema, kredit sumber data, dan tombol keluar.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final noteCount =
        context.select<NotesProvider, int>((p) => p.notes.length);
    final favoriteCount =
        context.select<FavoriteProvider, int>((p) => p.favorites.length);
    final themeMode =
        context.select<ThemeProvider, ThemeMode>((p) => p.themeMode);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Material(
              color: Theme.of(context).colorScheme.surface,
              elevation: 2,
              shadowColor: const Color(0x22000000),
              borderRadius: BorderRadius.circular(36),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: 'Kembali',
                        icon: const Icon(Icons.arrow_back),
                        // Sama dengan tombol back sistem di MainShell.
                        onPressed: () =>
                            context.read<NavigationProvider>().goHome(),
                      ),
                    ),
                    const _AccountHeader(),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            value: favoriteCount,
                            label: 'Favorit',
                            onTap: () => context
                                .read<NavigationProvider>()
                                .goTo(NavigationProvider.favorite),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _StatCard(
                            value: noteCount,
                            label: 'Catatan',
                            onTap: () => MyNotesPage.open(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _ProfileTile(
                      icon: Icons.person_outline,
                      color: AppColors.tropicana,
                      title: 'Edit Profil',
                      subtitle: 'Ubah nama dan foto',
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => EditProfileDialog(
                          currentName:
                              context.read<AuthProvider>().displayLabel,
                        ),
                      ),
                    ),
                    const _SoftDivider(),
                    _ProfileTile(
                      icon: Icons.edit_note,
                      color: AppColors.mandarin,
                      title: 'Catatan Saya',
                      subtitle: noteCount == 0
                          ? 'Belum ada catatan'
                          : '$noteCount catatan',
                      onTap: () => MyNotesPage.open(context),
                    ),
                    const _SoftDivider(),
                    _ProfileTile(
                      icon: Icons.favorite_border,
                      color: AppColors.sengaSengana,
                      title: 'Resep Favorit',
                      subtitle: favoriteCount == 0
                          ? 'Belum ada resep favorit'
                          : '$favoriteCount resep',
                      onTap: () => context
                          .read<NavigationProvider>()
                          .goTo(NavigationProvider.favorite),
                    ),
                    const _SoftDivider(),
                    const SyncTile(),
                    const _SoftDivider(),
                    _ProfileTile(
                      icon: Icons.notifications_outlined,
                      color: AppColors.mandarin,
                      title: 'Notifikasi',
                      subtitle: 'Info keamanan dan resep terbaru',
                      onTap: () => NotificationsPage.open(context),
                    ),
                    const _SoftDivider(),
                    _ProfileTile(
                      icon: Icons.feedback_outlined,
                      color: AppColors.tropicana,
                      title: 'Kirim masukan',
                      subtitle: 'Ceritakan pengalamanmu memakai CookingTime',
                      onTap: () => showFeedbackSheet(context),
                    ),
                    const SizedBox(height: 20),
                    const _SectionLabel('Tampilan'),
                    _ThemeSelector(current: themeMode),
                    const SizedBox(height: 20),
                    const _SectionLabel('Tentang'),
                    const _AboutCard(),
                    const SizedBox(height: 24),
                    PillButton(
                      label: 'Keluar',
                      icon: Icons.logout,
                      backgroundColor: AppColors.sengaSengana,
                      onPressed: () async {
                        final auth = context.read<AuthProvider>();
                        // Lepas token perangkat dari akun sebelum keluar.
                        await context
                            .read<NotificationProvider>()
                            .detachToken();
                        await auth.logout();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
      ),
    );
  }
}

/// Avatar (foto atau inisial nama) dengan hiasan titik lembut, nama, dan email.
class _AccountHeader extends StatelessWidget {
  const _AccountHeader();

  String _initialOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  static Widget _dot(double x, double y, double size, Color color) {
    return Align(
      alignment: Alignment(x, y),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = context.select<AuthProvider, String>((p) => p.displayLabel);
    final email = context.select<AuthProvider, String>((p) => p.email ?? '');

    return Column(
      children: [
        SizedBox(
          height: 132,
          width: double.infinity,
          child: Stack(
            children: [
              _dot(-0.7, -0.6, 8, AppColors.mandarin),
              _dot(-0.5, 0.5, 6, AppColors.kiwiColada),
              _dot(-0.85, 0.2, 10, AppColors.daisyDesi),
              _dot(0.6, -0.8, 6, AppColors.sengaSengana),
              _dot(0.75, -0.1, 10, AppColors.kiwiColada),
              _dot(0.5, 0.7, 8, AppColors.daisyDesi),
              Center(
                child: Container(
                  width: 124,
                  height: 124,
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.daisyDesi,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x33F57D44),
                        blurRadius: 24,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ProfilePhoto(
                    fallback: Text(
                      _initialOf(name),
                      style: textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          name,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (email.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: const ShapeDecoration(
              color: AppColors.vanillaCream,
              shape: StadiumBorder(),
            ),
            child: Text(
              email,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Kartu kecil statistik dari data asli aplikasi.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.onTap,
  });

  final int value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.vanillaCream,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Text(
                '$value',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoftDivider extends StatelessWidget {
  const _SoftDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 58,
      color: AppColors.textSecondary.withValues(alpha: 0.15),
    );
  }
}

/// Baris menu: ikon berlatar pastel, judul, keterangan, dan panah.
class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector({required this.current});

  final ThemeMode current;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ThemeProvider>();

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        CategoryItem(
          label: 'Terang',
          icon: Icons.light_mode,
          selected: current == ThemeMode.light,
          onTap: () => provider.setThemeMode(ThemeMode.light),
        ),
        CategoryItem(
          label: 'Gelap',
          icon: Icons.dark_mode,
          selected: current == ThemeMode.dark,
          onTap: () => provider.setThemeMode(ThemeMode.dark),
        ),
        CategoryItem(
          label: 'Ikuti sistem',
          icon: Icons.brightness_auto,
          selected: current == ThemeMode.system,
          onTap: () => provider.setThemeMode(ThemeMode.system),
        ),
      ],
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.vanillaCream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Data resep dan gambar makanan berasal dari TheMealDB '
        '(themealdb.com). Masukan dikirim ke API simulasi JSONPlaceholder '
        'dan tidak disimpan.',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
      ),
    );
  }
}