import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../state/auth_provider.dart';
import '../state/navigation_provider.dart';
import '../state/recipe_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/category_item.dart';
import '../widgets/favorite_widgets.dart';
import '../widgets/recipe_card.dart';
import '../widgets/state_view.dart';
import 'detail_page.dart';

/// Halaman Beranda: header Mandarin dengan sapaan dan kolom cari, banner
/// rekomendasi, chip kategori, dan kartu resep yang digeser ke samping.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HomeHeader(),
            SizedBox(height: 20),
            _FeaturedBanner(),
            SizedBox(height: 20),
            _CategorySection(),
            SizedBox(height: 16),
            _RecipeSection(),
            SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------
// Header
// -----------------------------------------------------------------------

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  String _initialOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = context.select<AuthProvider, String>((p) => p.displayLabel);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      decoration: const BoxDecoration(
        color: AppColors.mandarin,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.white,
                  child: Text(
                    _initialOf(name),
                    style: const TextStyle(
                      color: AppColors.sengaSengana,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo,',
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: Colors.black,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Lapar? Mau masak apa\nhari ini?',
              style: textTheme.headlineSmall?.copyWith(
                color: Colors.black,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 16),
            _SearchBar(
              onTap: () => context
                  .read<NavigationProvider>()
                  .goTo(NavigationProvider.search),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tampak seperti kolom cari, tetapi hanya tombol yang membuka tab Cari.
class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(Icons.search, color: AppColors.textSecondary),
                const SizedBox(width: 12),
                Text(
                  'Cari resep...',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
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
// Banner rekomendasi
// -----------------------------------------------------------------------

class _FeaturedBanner extends StatelessWidget {
  const _FeaturedBanner();

  /// Memilih satu resep yang tetap sepanjang hari dan berganti besok.
  Recipe _pick(List<Recipe> recipes) {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year)).inDays;
    return recipes[dayOfYear % recipes.length];
  }

  @override
  Widget build(BuildContext context) {
    final feed = context.select<RecipeProvider, Future<List<Recipe>>>(
      (p) => p.feedFuture,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: FutureBuilder<List<Recipe>>(
        future: feed,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const _BannerSkeleton();
          }
          final recipes = snapshot.data;
          // Bila gagal atau kosong, banner disembunyikan. Daftar resep di
          // bawahnya menampilkan pesan kesalahan beserta tombol "Coba lagi".
          if (snapshot.hasError || recipes == null || recipes.isEmpty) {
            return const SizedBox.shrink();
          }

          final picked = _pick(recipes);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => DetailPage.open(context, picked),
            child: _BannerCard(recipe: picked),
          );
        },
      ),
    );
  }
}

class _BannerSkeleton extends StatelessWidget {
  const _BannerSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: AppColors.daisyDesi,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.mandarin),
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      height: 150,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.sengaSengana,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rekomendasi hari ini',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.daisyDesi,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  recipe.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lihat resep',
                      style: TextStyle(
                        color: AppColors.daisyDesi,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward,
                      size: 16,
                      color: AppColors.daisyDesi,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ClipOval(
            child: RecipeImage(url: recipe.thumbnail, width: 108, height: 108),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------
// Kategori
// -----------------------------------------------------------------------

class _CategorySection extends StatelessWidget {
  const _CategorySection();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();

    return SizedBox(
      height: 52,
      child: FutureBuilder<List<RecipeCategory>>(
        future: provider.categoriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.mandarin,
                ),
              ),
            );
          }
          if (snapshot.hasError) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Kategori gagal dimuat'),
                TextButton(
                  onPressed: provider.reloadCategories,
                  child: const Text('Coba lagi'),
                ),
              ],
            );
          }

          final categories = snapshot.data ?? const <RecipeCategory>[];
          return ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            children: [
              CategoryItem(
                label: 'Semua',
                icon: categoryIcon(null),
                selected: provider.homeCategory == null,
                onTap: () => provider.selectHomeCategory(null),
              ),
              for (final category in categories) ...[
                const SizedBox(width: 10),
                CategoryItem(
                  label: category.label,
                  icon: categoryIcon(category.name),
                  selected: provider.homeCategory == category.name,
                  onTap: () => provider.selectHomeCategory(category.name),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------
// Daftar resep
// -----------------------------------------------------------------------

class _RecipeSection extends StatelessWidget {
  const _RecipeSection();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final category = provider.homeCategory;
    final title =
        category == null ? 'Resep Pilihan' : RecipeCategory.labelFor(category);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 250,
          child: FutureBuilder<List<Recipe>>(
            future: provider.homeFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const StateView.loading(message: 'Memuat resep...');
              }
              if (snapshot.hasError) {
                return StateView.fromError(
                  snapshot.error!,
                  onRetry: provider.reloadHome,
                );
              }

              final recipes = snapshot.data ?? const <Recipe>[];
              if (recipes.isEmpty) {
                return const StateView.empty(
                  message: 'Belum ada resep untuk kategori ini.',
                );
              }

              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 6,
                ),
                itemCount: recipes.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: 14),
                itemBuilder: (context, index) {
                  final recipe = recipes[index];
                  return FavoriteRecipeCard(
                    recipe: recipe,
                    width: 168,
                    onTap: () => DetailPage.open(context, recipe),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}