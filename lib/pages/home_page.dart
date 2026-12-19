import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../state/auth_provider.dart';
import '../state/recipe_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/state_view.dart';

/// Halaman uji Tahap 3: membuktikan data TheMealDB, kategori, pencarian,
/// serta keadaan loading/error/kosong. Akan diganti Home sebenarnya
/// (sesuai desain) pada Tahap 4.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = context.select<AuthProvider, String>((p) => p.displayLabel);

    return Scaffold(
      appBar: AppBar(
        title: const Text('CookingTime'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Text(
              'Halo, $name!',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) =>
                  context.read<RecipeProvider>().search(value),
              decoration: InputDecoration(
                hintText: 'Cari nama resep, mis. chicken',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const _CategoryBar(),
          const Expanded(child: _RecipeList()),
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();

    return SizedBox(
      height: 56,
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              _CategoryChip(
                label: 'Semua',
                selected: provider.selectedCategory == null,
                onSelected: () => provider.selectCategory(null),
              ),
              for (final category in categories)
                _CategoryChip(
                  label: category.label,
                  selected: provider.selectedCategory == category.name,
                  onSelected: () => provider.selectCategory(category.name),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onSelected(),
        selectedColor: AppColors.mandarin,
        backgroundColor: Colors.white,
        shape: const StadiumBorder(),
        side: BorderSide.none,
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RecipeList extends StatelessWidget {
  const _RecipeList();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();

    return FutureBuilder<List<Recipe>>(
      future: provider.recipesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const StateView.loading(message: 'Memuat resep...');
        }
        if (snapshot.hasError) {
          return StateView.fromError(
            snapshot.error!,
            onRetry: provider.reload,
          );
        }

        final recipes = snapshot.data ?? const <Recipe>[];
        if (recipes.isEmpty) {
          return const StateView.empty(
            message: 'Resep tidak ditemukan. Coba kata kunci atau kategori '
                'lain.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: recipes.length,
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (context, index) =>
              _RecipeTile(recipe: recipes[index]),
        );
      },
    );
  }
}

class _RecipeTile extends StatelessWidget {
  const _RecipeTile({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final subtitle =
        [recipe.category, recipe.area].where((e) => e.isNotEmpty).join(' • ');

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 56,
          height: 56,
          child: recipe.thumbnail.isEmpty
              ? const ColoredBox(
                  color: AppColors.daisyDesi,
                  child: Icon(Icons.restaurant, color: AppColors.mandarin),
                )
              : CachedNetworkImage(
                  imageUrl: recipe.thumbnail,
                  fit: BoxFit.cover,
                  placeholder: (context, url) =>
                      const ColoredBox(color: AppColors.daisyDesi),
                  errorWidget: (context, url, error) => const ColoredBox(
                    color: AppColors.daisyDesi,
                    child: Icon(Icons.restaurant, color: AppColors.mandarin),
                  ),
                ),
        ),
      ),
      title: Text(
        recipe.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: subtitle.isEmpty ? null : Text(subtitle),
    );
  }
}