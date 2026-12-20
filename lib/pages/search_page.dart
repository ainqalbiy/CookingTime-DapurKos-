import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/recipe_category.dart';
import '../models/recipe_search_result.dart';
import '../state/recipe_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/category_item.dart';
import '../widgets/favorite_widgets.dart';
import '../widgets/state_view.dart';
import 'detail_page.dart';

/// Halaman Cari: kolom cari dengan jeda ketik, riwayat pencarian, rel
/// kategori vertikal di kiri, dan hasil di kanan.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  /// Jeda setelah berhenti mengetik sebelum pencarian dijalankan.
  static const Duration _debounce = Duration(milliseconds: 500);

  late final TextEditingController _controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: context.read<RecipeProvider>().searchQuery,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _timer?.cancel();
    _timer = Timer(_debounce, () {
      if (mounted) context.read<RecipeProvider>().search(value);
    });
  }

  void _onSubmitted(String value) {
    _timer?.cancel();
    context.read<RecipeProvider>().search(value, saveToHistory: true);
  }

  void _applyHistory(String query) {
    _timer?.cancel();
    _controller.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    context.read<RecipeProvider>().search(query, saveToHistory: true);
  }

  void _clear() {
    _timer?.cancel();
    _controller.clear();
    context.read<RecipeProvider>().search('');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Text(
                'Cari Resep',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SearchField(
                controller: _controller,
                onChanged: _onChanged,
                onSubmitted: _onSubmitted,
                onClear: _clear,
              ),
            ),
            const SizedBox(height: 8),
            _HistoryBar(onSelected: _applyHistory),
            const SizedBox(height: 8),
            const Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CategoryRail(),
                  Expanded(child: _SearchResults()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------
// Kolom cari dan riwayat
// -----------------------------------------------------------------------

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: const Color(0x33000000),
      shape: const StadiumBorder(),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, child) {
          return TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            style: const TextStyle(color: AppColors.textPrimary),
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            decoration: InputDecoration(
              hintText: 'Cari nama resep, mis. chicken',
              hintStyle: const TextStyle(color: AppColors.textSecondary),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: value.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.close),
                      onPressed: onClear,
                    ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Deretan riwayat pencarian. Hanya tampil bila belum ada kata kunci aktif.
class _HistoryBar extends StatelessWidget {
  const _HistoryBar({required this.onSelected});

  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final history = provider.searchHistory;

    if (provider.searchQuery.isNotEmpty || history.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 20, right: 8),
              itemCount: history.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) => _HistoryChip(
                label: history[index],
                onTap: () => onSelected(history[index]),
              ),
            ),
          ),
          TextButton(
            onPressed: provider.clearSearchHistory,
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}

class _HistoryChip extends StatelessWidget {
  const _HistoryChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.white,
        elevation: 1,
        shadowColor: const Color(0x33000000),
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.history,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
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

// -----------------------------------------------------------------------
// Rel kategori vertikal
// -----------------------------------------------------------------------

class _CategoryRail extends StatelessWidget {
  const _CategoryRail();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final selected = provider.searchCategory;
    // Daftar tetap (bukan dari API) agar rel tetap tampil saat offline.
    final items = <String?>[null, ...RecipeCategory.supportedNames];

    return Container(
      width: 84,
      margin: const EdgeInsets.fromLTRB(20, 4, 0, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 10),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final name = items[index];
            return _RailItem(
              label: name == null ? 'Semua' : RecipeCategory.labelFor(name),
              icon: categoryIcon(name),
              selected: name == selected,
              onTap: () => provider.selectSearchCategory(name),
            );
          },
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color:
                    selected ? AppColors.sengaSengana : AppColors.vanillaCream,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 22,
                color: selected ? Colors.white : AppColors.mandarin,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                fontSize: 11,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color:
                    selected ? AppColors.sengaSengana : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------
// Hasil pencarian
// -----------------------------------------------------------------------

class _SearchResults extends StatelessWidget {
  const _SearchResults();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();

    return FutureBuilder<RecipeSearchResult>(
      future: provider.searchFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const StateView.loading(message: 'Mencari resep...');
        }
        if (snapshot.hasError) {
          return StateView.fromError(
            snapshot.error!,
            onRetry: provider.reloadSearch,
          );
        }

        final result = snapshot.data;
        if (result == null || result.isEmpty) {
          final query = provider.searchQuery;
          return StateView.empty(
            message: query.isEmpty
                ? 'Belum ada resep untuk kategori ini.'
                : 'Tidak ada resep untuk "$query". Coba kata kunci atau '
                    'kategori lain.',
          );
        }

        return Column(
          children: [
            if (result.fromCache) _OfflineBanner(result: result),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 4, 20, 16),
                itemCount: result.recipes.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final recipe = result.recipes[index];
                  return SizedBox(
                    height: 200,
                    child: FavoriteRecipeCard(
                      recipe: recipe,
                      onTap: () => DetailPage.open(context, recipe),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Keterangan bahwa data berasal dari cache karena server tidak terjangkau.
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.result});

  final RecipeSearchResult result;

  String _description() {
    if (result.query.isNotEmpty) return ' untuk "${result.query}"';
    final category = result.category;
    if (category != null) {
      return ' untuk kategori ${RecipeCategory.labelFor(category)}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 20, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.daisyDesi,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.wifi_off, size: 18, color: AppColors.sengaSengana),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Tidak ada koneksi. Menampilkan hasil pencarian terakhir'
              '${_description()}.',
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}