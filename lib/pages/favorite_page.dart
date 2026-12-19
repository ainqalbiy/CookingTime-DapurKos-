import 'package:material_ui/material_ui.dart';

import '../widgets/state_view.dart';

/// Halaman sementara. Diganti halaman Favorit sebenarnya pada Tahap 6.
class FavoritePage extends StatelessWidget {
  const FavoritePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Resep Favorit')),
      body: const StateView.empty(
        icon: Icons.favorite_border,
        message: 'Resep favoritmu akan tampil di sini.',
      ),
    );
  }
}