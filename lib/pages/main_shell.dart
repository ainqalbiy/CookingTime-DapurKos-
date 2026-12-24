import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/navigation_provider.dart';
import '../widgets/bottom_navbar.dart';
import 'favorite_page.dart';
import 'home_page.dart';
import 'profile_page.dart';
import 'search_page.dart';

/// Kerangka halaman utama setelah login: empat tab dengan Bottom
/// Navigation Bar. Tab aktif disimpan di [NavigationProvider].
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Urutan harus sama dengan konstanta di NavigationProvider.
  static const List<Widget> _tabs = [
    HomePage(),
    SearchPage(),
    FavoritePage(),
    ProfilePage(),
  ];

  // Tab yang pernah dibuka. Tab baru dibangun saat pertama dikunjungi,
  // setelah itu dipertahankan oleh IndexedStack.
  final Set<int> _visited = {NavigationProvider.home};

  @override
  void initState() {
    super.initState();
    // Setiap shell baru (misalnya setelah login) selalu mulai di Beranda.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NavigationProvider>().goHome();
    });
  }

  @override
  Widget build(BuildContext context) {
    final index =
        context.select<NavigationProvider, int>((p) => p.currentIndex);
    _visited.add(index);

    return PopScope(
      // Di Beranda, tombol back menutup aplikasi. Di tab lain, kembali
      // dulu ke Beranda.
      canPop: index == NavigationProvider.home,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) context.read<NavigationProvider>().goHome();
      },
      child: Scaffold(
        body: IndexedStack(
          index: index,
          children: [
            for (var i = 0; i < _tabs.length; i++)
              _visited.contains(i) ? _tabs[i] : const SizedBox.shrink(),
          ],
        ),
        // Halaman Cari memakai sidebar sendiri dan tombol kembali, sehingga
        // Bottom Navigation Bar disembunyikan hanya di tab itu.
        bottomNavigationBar: index == NavigationProvider.search
            ? null
            : AppBottomNavBar(
                currentIndex: index,
                onTap: context.read<NavigationProvider>().goTo,
              ),
      ),
    );
  }
}