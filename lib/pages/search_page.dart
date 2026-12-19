import 'package:material_ui/material_ui.dart';

import '../widgets/state_view.dart';

/// Halaman sementara. Diganti halaman Cari sebenarnya pada Tahap 5.
class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cari Resep')),
      body: const StateView.empty(
        icon: Icons.search,
        message: 'Pencarian resep sedang disiapkan.',
      ),
    );
  }
}