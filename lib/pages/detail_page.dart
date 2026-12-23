import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../state/favorite_provider.dart';
import '../state/recipe_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/favorite_widgets.dart';
import '../widgets/notes_entry.dart';
import '../widgets/recipe_card.dart';
import '../widgets/state_view.dart';
import 'notes_page.dart';

/// Halaman detail resep. Menerima object [Recipe] dari halaman asal.
///
/// Foto, kategori, dan nama tampil langsung dari object yang dikirim.
/// Bahan dan langkah dimuat dari API bila resep yang dikirim masih
/// ringkasan (misalnya kartu hasil filter kategori).
class DetailPage extends StatelessWidget {
  const DetailPage({super.key, required this.recipe});

  final Recipe recipe;

  static const double _photoHeight = 340;
  static const double _overlap = 36;

  /// Membuka halaman detail untuk [recipe].
  static Future<void> open(BuildContext context, Recipe recipe) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => DetailPage(recipe: recipe)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final contentTop = _photoHeight - _overlap;

    return Scaffold(
      backgroundColor: AppColors.vanillaCream,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _photoHeight,
            child: RecipeImage(url: recipe.thumbnail),
          ),
          Positioned.fill(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(top: contentTop),
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  minHeight: media.size.height - contentTop,
                ),
                padding: EdgeInsets.fromLTRB(
                  24,
                  28,
                  24,
                  32 + media.padding.bottom,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Header(recipe: recipe),
                    const SizedBox(height: 16),
                    NotesEntry(
                      recipe: recipe,
                      onTap: () => NotesPage.open(context, recipe),
                    ),
                    const SizedBox(height: 20),
                    _DetailBody(recipe: recipe),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: media.padding.top + 8,
            left: 16,
            child: _RoundButton(
              icon: Icons.arrow_back,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          Positioned(
            top: media.padding.top + 8,
            right: 16,
            child: FavoriteToggleButton(recipe: recipe),
          ),
        ],
      ),
    );
  }
}

/// Label kategori dan nama resep.
class _Header extends StatelessWidget {
  const _Header({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recipe.category.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.daisyDesi,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              RecipeCategory.labelFor(recipe.category),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Text(
          recipe.name,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
        ),
      ],
    );
  }
}

/// Bahan dan langkah. Memuat detail dari API bila resep masih ringkasan.
class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    // Resep sudah lengkap: tampilkan langsung tanpa loading.
    if (recipe.hasDetails) return _DetailContent(recipe: recipe);

    // Resep favorit sudah tersimpan lengkap di SQLite: pakai itu, sehingga
    // detailnya tetap terbuka tanpa internet.
    final saved = context.select<FavoriteProvider, Recipe?>(
      (p) => p.detailedRecipe(recipe.id),
    );
    if (saved != null) return _DetailContent(recipe: saved);

    final provider = context.watch<RecipeProvider>();

    return FutureBuilder<Recipe>(
      future: provider.detailFuture(recipe),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 220,
            child: StateView.loading(message: 'Memuat resep...'),
          );
        }
        if (snapshot.hasError) {
          return SizedBox(
            height: 300,
            child: StateView.fromError(
              snapshot.error!,
              onRetry: () => provider.reloadDetail(recipe),
            ),
          );
        }

        final full = snapshot.data;
        if (full == null) {
          return const SizedBox(
            height: 220,
            child: StateView.empty(message: 'Detail resep tidak tersedia.'),
          );
        }
        return _DetailContent(recipe: full);
      },
    );
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final steps = recipe.steps;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _InfoChip(
                icon: Icons.public,
                value: recipe.area.isEmpty ? '-' : recipe.area,
                caption: 'Asal',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _InfoChip(
                icon: Icons.shopping_basket,
                value: '${recipe.ingredients.length}',
                caption: 'Bahan',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _InfoChip(
                icon: Icons.format_list_numbered,
                value: '${steps.length}',
                caption: 'Langkah',
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        const _SectionTitle('Bahan'),
        const SizedBox(height: 8),
        if (recipe.ingredients.isEmpty)
          const Text('Daftar bahan tidak tersedia.')
        else
          for (final ingredient in recipe.ingredients)
            _IngredientRow(ingredient: ingredient),
        const SizedBox(height: 28),
        const _SectionTitle('Langkah'),
        const SizedBox(height: 8),
        if (steps.isEmpty)
          const Text('Langkah memasak tidak tersedia.')
        else
          for (var i = 0; i < steps.length; i++)
            _StepRow(number: i + 1, text: steps[i]),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.value,
    required this.caption,
  });

  final IconData icon;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.daisyDesi,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: AppColors.sengaSengana),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            // Warna tetap: latar chip selalu kuning, juga di mode gelap.
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            caption,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({required this.ingredient});

  final RecipeIngredient ingredient;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.mandarin,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (ingredient.measure.isNotEmpty)
                    TextSpan(
                      text: '${ingredient.measure} ',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  TextSpan(text: ingredient.name),
                ],
              ),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.4,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.sengaSengana,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: const Color(0x33000000),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}