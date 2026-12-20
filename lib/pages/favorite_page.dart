import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/favorite.dart';
import '../models/recipe_category.dart';
import '../state/favorite_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/recipe_card.dart';
import '../widgets/state_view.dart';
import 'detail_page.dart';

/// Halaman Favorit: daftar resep tersimpan dengan foto, nama, kategori,
/// tanggal simpan, dan tombol hapus. Dapat dibuka tanpa internet.
class FavoritePage extends StatelessWidget {
  const FavoritePage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FavoriteProvider>();
    final favorites = provider.favorites;
    final textTheme = Theme.of(context).textTheme;

    final Widget body;
    if (!provider.isLoaded) {
      body = const StateView.loading(message: 'Memuat favorit...');
    } else if (favorites.isEmpty) {
      body = const StateView.empty(
        icon: Icons.favorite_border,
        message: 'Belum ada resep favorit.\n'
            'Ketuk ikon hati pada resep untuk menyimpannya.',
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        itemCount: favorites.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) =>
            _FavoriteTile(favorite: favorites[index]),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      'Resep Favorit',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (favorites.isNotEmpty)
                    Text(
                      '${favorites.length} resep',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({required this.favorite});

  final Favorite favorite;

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  String _formatDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';

  Future<void> _remove(BuildContext context) async {
    final provider = context.read<FavoriteProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final recipe = favorite.recipe;

    await provider.remove(favorite.recipeId);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Dihapus dari favorit'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () => provider.add(recipe),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final recipe = favorite.recipe;
    final textTheme = Theme.of(context).textTheme;
    final category = recipe.category.isEmpty
        ? ''
        : RecipeCategory.labelFor(recipe.category);

    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: const Color(0x33000000),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => DetailPage.open(context, recipe),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: RecipeImage(
                  url: recipe.thumbnail,
                  width: 84,
                  height: 84,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    if (category.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        category,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.mandarin,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      'Disimpan ${_formatDate(favorite.savedAt)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus dari favorit',
                icon: const Icon(
                  Icons.favorite,
                  color: AppColors.sengaSengana,
                ),
                onPressed: () => _remove(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}