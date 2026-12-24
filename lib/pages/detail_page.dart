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
    // Foto TheMealDB berbentuk persegi: setinggi lebar layar agar utuh,
    // tetapi paling banyak setengah tinggi layar.
    final photoHeight =
        media.size.width.clamp(0.0, media.size.height * 0.5).toDouble();
    final contentTop = photoHeight - _overlap;

    return Scaffold(
      backgroundColor: AppColors.vanillaCream,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: photoHeight,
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
                    top: Radius.circular(36),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Header(recipe: recipe),
                    const SizedBox(height: 12),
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

/// Nama resep sebagai judul utama.
class _Header extends StatelessWidget {
  const _Header({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    return Text(
      recipe.name,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
    );
  }
}

/// Bahan dan langkah. Memuat detail dari API bila resep masih ringkasan.
class _DetailBody extends StatefulWidget {
  const _DetailBody({required this.recipe});

  final Recipe recipe;

  @override
  State<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends State<_DetailBody> {
  // State lokal tampilan: tab mana yang terbuka. Disimpan di sini agar tidak
  // kembali ke Bahan saat sumber data berganti (mis. setelah difavoritkan).
  bool _showSteps = false;

  Widget _content(Recipe full, Widget notes) {
    return _DetailContent(
      recipe: full,
      notes: notes,
      showSteps: _showSteps,
      onTabChanged: (value) => setState(() => _showSteps = value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    // Catatan tetap bisa dibuka walaupun detail resep gagal dimuat.
    final Widget notes = NotesEntry(
      recipe: recipe,
      onTap: () => NotesPage.open(context, recipe),
    );

    // Resep sudah lengkap: tampilkan langsung tanpa loading.
    if (recipe.hasDetails) return _content(recipe, notes);

    // Resep favorit sudah tersimpan lengkap di SQLite: pakai itu, sehingga
    // detailnya tetap terbuka tanpa internet.
    final saved = context.select<FavoriteProvider, Recipe?>(
      (p) => p.detailedRecipe(recipe.id),
    );
    if (saved != null) return _content(saved, notes);

    final provider = context.watch<RecipeProvider>();

    Widget withNotes(Widget state) => Column(children: [notes, state]);

    return FutureBuilder<Recipe>(
      future: provider.detailFuture(recipe),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return withNotes(
            const SizedBox(
              height: 220,
              child: StateView.loading(message: 'Memuat resep...'),
            ),
          );
        }
        if (snapshot.hasError) {
          return withNotes(
            SizedBox(
              height: 300,
              child: StateView.fromError(
                snapshot.error!,
                onRetry: () => provider.reloadDetail(recipe),
              ),
            ),
          );
        }

        final full = snapshot.data;
        if (full == null) {
          return withNotes(
            const SizedBox(
              height: 220,
              child: StateView.empty(message: 'Detail resep tidak tersedia.'),
            ),
          );
        }
        return _content(full, notes);
      },
    );
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({
    required this.recipe,
    required this.notes,
    required this.showSteps,
    required this.onTabChanged,
  });

  final Recipe recipe;
  final Widget notes;
  final bool showSteps;
  final ValueChanged<bool> onTabChanged;

  /// Ringkasan yang disusun hanya dari data resep (sumber data tidak
  /// menyediakan deskripsi).
  String get _summary {
    final parts = <String>[
      if (recipe.area.isNotEmpty) 'Masakan ${recipe.area}',
      if (recipe.tags.isNotEmpty) recipe.tags.join(', '),
    ];
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final steps = recipe.steps;
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurface.withValues(
          alpha: 0.65,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_summary.isNotEmpty) ...[
          Text(
            _summary,
            style: textTheme.bodyMedium?.copyWith(color: muted, height: 1.5),
          ),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Expanded(
              child: _InfoItem(
                icon: Icons.public,
                value: recipe.area.isEmpty ? 'Asal -' : recipe.area,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _InfoItem(
                icon: Icons.restaurant_menu,
                value: recipe.category.isEmpty
                    ? 'Resep'
                    : RecipeCategory.labelFor(recipe.category),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _InfoItem(
                icon: Icons.shopping_basket,
                value: '${recipe.ingredients.length} bahan',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _InfoItem(
                icon: Icons.format_list_numbered,
                value: '${steps.length} langkah',
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        notes,
        const SizedBox(height: 20),
        _SegmentedTabs(showSteps: showSteps, onChanged: onTabChanged),
        const SizedBox(height: 24),
        Text(
          showSteps ? 'Cara Memasak' : 'Daftar Bahan',
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          showSteps
              ? '${steps.length} tahap'
              : '${recipe.ingredients.length} item',
          style: textTheme.bodySmall?.copyWith(color: muted),
        ),
        const SizedBox(height: 12),
        if (showSteps)
          if (steps.isEmpty)
            const Text('Langkah memasak tidak tersedia.')
          else
            for (var i = 0; i < steps.length; i++)
              _StepRow(number: i + 1, text: steps[i])
        else if (recipe.ingredients.isEmpty)
          const Text('Daftar bahan tidak tersedia.')
        else
          for (final ingredient in recipe.ingredients)
            _IngredientRow(ingredient: ingredient),
      ],
    );
  }
}

/// Satu informasi singkat: ikon dalam lingkaran dan teks.
class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.vanillaCream,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: AppColors.sengaSengana),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Tab bersegmen "Bahan" dan "Langkah".
class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({required this.showSteps, required this.onChanged});

  final bool showSteps;
  final ValueChanged<bool> onChanged;

  Widget _tab(String label, bool value) {
    final selected = showSteps == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? AppColors.sengaSengana : Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => onChanged(value),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: const ShapeDecoration(
        color: AppColors.vanillaCream,
        shape: StadiumBorder(),
      ),
      child: Row(children: [_tab('Bahan', false), _tab('Langkah', true)]),
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({required this.ingredient});

  final RecipeIngredient ingredient;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.vanillaCream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.restaurant,
              size: 18,
              color: AppColors.mandarin,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              ingredient.name,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (ingredient.measure.isNotEmpty) ...[
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: Text(
                ingredient.measure,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
          ],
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
      // Semi-transparan agar menyatu dengan foto tetapi tetap terlihat.
      color: Colors.white.withValues(alpha: 0.85),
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