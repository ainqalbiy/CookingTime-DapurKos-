import 'package:material_ui/material_ui.dart';

/// Bottom Navigation Bar CookingTime dengan empat menu utama:
/// Beranda, Cari, Favorit, dan Profil. Warna latar mengikuti tema.
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.vertical(top: Radius.circular(24));

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 16,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: onTap,
          elevation: 0,
          backgroundColor: Colors.transparent,
          items: const [
            BottomNavigationBarItem(
              icon: _NavIcon(Icons.home_outlined),
              activeIcon: _NavIcon(Icons.home, active: true),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: _NavIcon(Icons.search),
              activeIcon: _NavIcon(Icons.search, active: true),
              label: 'Cari',
            ),
            BottomNavigationBarItem(
              icon: _NavIcon(Icons.favorite_border),
              activeIcon: _NavIcon(Icons.favorite, active: true),
              label: 'Favorit',
            ),
            BottomNavigationBarItem(
              icon: _NavIcon(Icons.person_outline),
              activeIcon: _NavIcon(Icons.person, active: true),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

/// Ikon menu dengan garis penanda di atasnya saat halaman aktif.
class _NavIcon extends StatelessWidget {
  const _NavIcon(this.icon, {this.active = false});

  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 3,
          decoration: BoxDecoration(
            color: active
                ? Theme.of(context).colorScheme.primary
                : Colors.transparent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 4),
        Icon(icon),
      ],
    );
  }
}
