import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../models/recipe_note.dart';
import '../state/notes_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_format.dart';
import '../widgets/state_view.dart';
import 'notes_page.dart';

/// Catatan Saya: daftar semua catatan lintas resep. Mengetuk sebuah catatan
/// membuka halaman Notes untuk resep itu.
class MyNotesPage extends StatelessWidget {
  const MyNotesPage({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const MyNotesPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotesProvider>();
    final notes = provider.notes;

    final Widget body;
    if (!provider.isLoaded) {
      body = const StateView.loading(message: 'Memuat catatan...');
    } else if (notes.isEmpty) {
      body = const StateView.empty(
        icon: Icons.edit_note,
        message: 'Belum ada catatan.\n'
            'Buka sebuah resep lalu ketuk "Catatan modifikasi".',
      );
    } else {
      final recipeCount = {for (final n in notes) n.recipeId}.length;
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        itemCount: notes.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Text(
              '${notes.length} catatan dari $recipeCount resep',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            );
          }
          return _NoteTile(note: notes[index - 1]);
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Catatan Saya')),
      body: body,
    );
  }
}

class _NoteTile extends StatelessWidget {
  const _NoteTile({required this.note});

  final RecipeNote note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: 1,
      shadowColor: const Color(0x33000000),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Halaman Notes hanya butuh id dan nama resep.
        onTap: () => NotesPage.open(
          context,
          Recipe(id: note.recipeId, name: note.recipeName),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.restaurant_menu,
                    size: 18,
                    color: AppColors.mandarin,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      note.recipeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                note.content,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
              const SizedBox(height: 8),
              Text(
                formatDateTime(note.updatedAt),
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}