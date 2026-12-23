import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../state/favorite_provider.dart';
import '../theme/app_colors.dart';
import 'favorite_widgets.dart';
import 'recipe_card.dart';

/// Kartu resep besar di Beranda: foto bulat, nama, kategori, tombol
/// favorit, dan ajakan membuka detail.
class PopularRecipeCard extends StatelessWidget {
  const PopularRecipeCard({
    super.key,
    required this.recipe,
    required this.onTap,
    this.width = 196,
  });

  final Recipe recipe;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final isFavorite = context.select<FavoriteProvider, bool>(
      (p) => p.isFavorite(recipe.id),
    );

    return SizedBox(
      width: width,
      child: Material(
        color: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x33000000),
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Foto mengisi sisa ruang, jadi mengecil bila teks besar.
                    Expanded(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ClipOval(
                            child: RecipeImage(url: recipe.thumbnail),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      recipe.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (recipe.category.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        RecipeCategory.labelFor(recipe.category),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: const ShapeDecoration(
                        color: AppColors.mandarin,
                        shape: StadiumBorder(),
                      ),
                      child: const Text(
                        'Lihat Resep',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Material(
                  color: AppColors.vanillaCream,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => toggleFavoriteWithFeedback(context, recipe),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        size: 22,
                        color: AppColors.sengaSengana,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
