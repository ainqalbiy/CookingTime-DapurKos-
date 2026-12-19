import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/pill_button.dart';

/// Halaman profil dasar: identitas akun dan tombol keluar.
/// Preferensi, tema, dan kredit sumber data ditambahkan pada Tahap 8.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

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

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.mandarin,
                  child: Text(
                    _initialOf(name),
                    style: textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: 220,
                  child: PillButton(
                    label: 'Keluar',
                    icon: Icons.logout,
                    backgroundColor: AppColors.sengaSengana,
                    onPressed: () => context.read<AuthProvider>().logout(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}