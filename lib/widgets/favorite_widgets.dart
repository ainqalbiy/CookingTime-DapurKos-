import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../state/favorite_provider.dart';
import '../theme/app_colors.dart';
import 'recipe_card.dart';

/// Menambah atau menghapus favorit, lalu menampilkan pemberitahuan singkat.
Future<void> toggleFavoriteWithFeedback(
  BuildContext context,
  Recipe recipe,
) async {
  final provider = context.read<FavoriteProvider>();
  final messenger = ScaffoldMessenger.of(context);

  final nowFavorite = await provider.toggle(recipe);
  if (nowFavorite == null) return;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          nowFavorite ? 'Ditambahkan ke favorit' : 'Dihapus dari favorit',
        ),
      ),
    );
}

/// [RecipeCard] yang terhubung ke FavoriteProvider: tombol hatinya
/// mengikuti status favorit dan bisa diketuk.
class FavoriteRecipeCard extends StatelessWidget {
  const FavoriteRecipeCard({
    super.key,
    required this.recipe,
    this.width,
    this.onTap,
  });

  final Recipe recipe;
  final double? width;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isFavorite = context.select<FavoriteProvider, bool>(
      (p) => p.isFavorite(recipe.id),
    );

    return RecipeCard(
      recipe: recipe,
      width: width,
      onTap: onTap,
      isFavorite: isFavorite,
      onFavoriteTap: () => toggleFavoriteWithFeedback(context, recipe),
    );
  }
}

/// Tombol hati bulat putih (dipakai di halaman Detail).
class FavoriteToggleButton extends StatelessWidget {
  const FavoriteToggleButton({super.key, required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final isFavorite = context.select<FavoriteProvider, bool>(
      (p) => p.isFavorite(recipe.id),
    );

    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: const Color(0x33000000),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => toggleFavoriteWithFeedback(context, recipe),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(
            isFavorite ? Icons.favorite : Icons.favorite_border,
            color: AppColors.sengaSengana,
          ),
        ),
      ),
    );
  }
}