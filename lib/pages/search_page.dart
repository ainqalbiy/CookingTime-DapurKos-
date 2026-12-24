import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/recipe_category.dart';
import '../models/recipe_search_result.dart';
import '../state/navigation_provider.dart';
import '../state/recipe_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/favorite_widgets.dart';
import '../widgets/state_view.dart';
import 'detail_page.dart';

/// Lebar sidebar kategori, dan tambahan untuk tonjolan penanda.
const double _sidebarWidth = 62;
const double _bumpWidth = 14;

/// Warna hangat sidebar: Daisy Desi yang dilembutkan dengan putih, senada
/// dengan warna utama aplikasi.
final Color _sidebarColor =
    Color.lerp(AppColors.daisyDesi, Colors.white, 0.3)!;

/// Halaman Cari: sidebar kategori vertikal di kiri (dengan tombol kembali),
/// lalu panel putih berisi kolom cari, riwayat, dan hasil.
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
      backgroundColor: _sidebarColor,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // Panel konten di kanan.
            Positioned(
              left: _sidebarWidth,
              top: 8,
              right: 0,
              bottom: 0,
              child: Material(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(32),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 16, 16),
                      child: Text(
                        'Cari Resep',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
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
                    const Expanded(child: _SearchResults()),
                  ],
                ),
              ),
            ),
            // Sidebar digambar terakhir agar tonjolan penanda terlihat.
            const Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: _sidebarWidth + _bumpWidth,
              child: _Sidebar(),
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
      color: AppColors.vanillaCream,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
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
                    hintText: 'Mis. chicken',
                    hintStyle: const TextStyle(
                      color: AppColors.textSecondary,
                    ),
                    suffixIcon: value.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus',
                            icon: const Icon(
                              Icons.close,
                              color: AppColors.textSecondary,
                            ),
                            onPressed: onClear,
                          ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                  ),
                );
              },
            ),
          ),
          Material(
            color: _sidebarColor,
            borderRadius: BorderRadius.circular(16),
            child: IconButton(
              tooltip: 'Cari',
              constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
              icon: const Icon(Icons.search, color: AppColors.textPrimary),
              onPressed: () {
                FocusScope.of(context).unfocus();
                onSubmitted(controller.text);
              },
            ),
          ),
        ],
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
              padding: const EdgeInsets.only(left: 16, right: 8),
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
        color: AppColors.vanillaCream,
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
// Sidebar kategori vertikal
// -----------------------------------------------------------------------

class _Sidebar extends StatelessWidget {
  const _Sidebar();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final selected = provider.searchCategory;
    // Daftar tetap (bukan dari API) agar tetap tampil saat offline.
    final items = <String?>[null, ...RecipeCategory.supportedNames];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _sidebarWidth,
          height: 64,
          child: Center(
            child: IconButton(
              tooltip: 'Kembali',
              icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
              // Sama dengan tombol back sistem di MainShell.
              onPressed: () {
                FocusScope.of(context).unfocus();
                context.read<NavigationProvider>().goHome();
              },
            ),
          ),
        ),
        // Bila layar pendek (mendatar atau keyboard terbuka), daftar
        // kategori bisa digulir.
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final name in items)
                      _SidebarItem(
                        label: name == null
                            ? 'Semua'
                            : RecipeCategory.labelFor(name),
                        selected: name == selected,
                        onTap: () => provider.selectSearchCategory(name),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Satu kategori dengan teks tegak (dibaca dari bawah ke atas). Kategori
/// terpilih bertitik Senga Sengana dan bertonjolan ke arah panel.
class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onTap,
            child: SizedBox(
              width: _sidebarWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (selected) ...[
                        const Icon(
                          Icons.circle,
                          size: 8,
                          color: AppColors.sengaSengana,
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (selected)
            GestureDetector(
              onTap: onTap,
              child: Container(
                width: _bumpWidth,
                height: 52,
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: _sidebarColor,
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.elliptical(_bumpWidth, 26),
                  ),
                ),
                child: const Icon(
                  Icons.chevron_right,
                  size: 12,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
        ],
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
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  16 + MediaQuery.paddingOf(context).bottom,
                ),
                itemCount: result.recipes.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final recipe = result.recipes[index];
                  return SizedBox(
                    height: 220,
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
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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