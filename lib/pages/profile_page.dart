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
import '../widgets/feedback_sheet.dart';
import '../widgets/pill_button.dart';
import '../widgets/sync_tile.dart';
import 'my_notes_page.dart';
import 'notifications_page.dart';

/// Halaman profil: informasi akun, ringkasan aktivitas, pilihan tema,
/// masukan, kredit sumber data, dan tombol keluar.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final noteCount =
        context.select<NotesProvider, int>((p) => p.notes.length);
    final favoriteCount =
        context.select<FavoriteProvider, int>((p) => p.favorites.length);
    final themeMode =
        context.select<ThemeProvider, ThemeMode>((p) => p.themeMode);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Text(
              'Profil',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            const _AccountCard(),
            const SizedBox(height: 24),
            const _SectionLabel('Aktivitas'),
            _ProfileTile(
              icon: Icons.edit_note,
              title: 'Catatan Saya',
              subtitle:
                  noteCount == 0 ? 'Belum ada catatan' : '$noteCount catatan',
              onTap: () => MyNotesPage.open(context),
            ),
            const SizedBox(height: 10),
            _ProfileTile(
              icon: Icons.favorite_border,
              title: 'Resep Favorit',
              subtitle: favoriteCount == 0
                  ? 'Belum ada resep favorit'
                  : '$favoriteCount resep',
              onTap: () => context
                  .read<NavigationProvider>()
                  .goTo(NavigationProvider.favorite),
            ),
            const SizedBox(height: 10),
            const SyncTile(),
            const SizedBox(height: 24),
            const _SectionLabel('Tampilan'),
            _ThemeSelector(current: themeMode),
            const SizedBox(height: 24),
            const _SectionLabel('Bantuan'),
            _ProfileTile(
              icon: Icons.notifications_outlined,
              title: 'Notifikasi',
              subtitle: 'Izin, token perangkat, dan riwayat pesan',
              onTap: () => NotificationsPage.open(context),
            ),
            const SizedBox(height: 10),
            _ProfileTile(
              icon: Icons.feedback_outlined,
              title: 'Kirim masukan',
              subtitle: 'Ceritakan pengalamanmu memakai CookingTime',
              onTap: () => showFeedbackSheet(context),
            ),
            const SizedBox(height: 24),
            const _SectionLabel('Tentang'),
            const _AboutCard(),
            const SizedBox(height: 28),
            PillButton(
              label: 'Keluar',
              icon: Icons.logout,
              backgroundColor: AppColors.sengaSengana,
              onPressed: () async {
                final auth = context.read<AuthProvider>();
                // Lepas token perangkat dari akun ini sebelum keluar.
                await context.read<NotificationProvider>().detachToken();
                await auth.logout();
              },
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

class _AccountCard extends StatelessWidget {
  const _AccountCard();

  String _initialOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = context.select<AuthProvider, String>((p) => p.displayLabel);
    final email = context.select<AuthProvider, String>((p) => p.email ?? '');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.mandarin,
            child: Text(
              _initialOf(name),
              style: textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.daisyDesi,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.sengaSengana),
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
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
            ],
          ),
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
        color: Theme.of(context).colorScheme.surface,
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