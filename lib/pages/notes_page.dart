import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../models/recipe_note.dart';
import '../state/notes_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_format.dart';
import '../utils/validators.dart';
import '../widgets/pill_button.dart';
import '../widgets/recipe_card.dart';
import '../widgets/state_view.dart';

/// Halaman Notes: membuat, melihat, mengubah, dan menghapus catatan
/// modifikasi untuk satu resep. Menerima object [Recipe] dari halaman Detail.
class NotesPage extends StatefulWidget {
  const NotesPage({super.key, required this.recipe});

  final Recipe recipe;

  /// Membuka halaman catatan untuk [recipe].
  static Future<void> open(BuildContext context, Recipe recipe) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => NotesPage(recipe: recipe)),
    );
  }

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  // Dibuat sekali agar StreamBuilder tidak berlangganan ulang setiap build.
  late final Stream<List<RecipeNote>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = context.read<NotesProvider>().watchNotesFor(widget.recipe.id);
  }

  void _showMessage(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  Future<void> _addNote() async {
    final text = await _showNoteEditor(context, title: 'Catatan baru');
    if (text == null || !mounted) return;

    await context.read<NotesProvider>().addNote(widget.recipe, text);
    if (!mounted) return;
    _showMessage('Catatan disimpan');
  }

  Future<void> _editNote(RecipeNote note) async {
    final text = await _showNoteEditor(
      context,
      title: 'Ubah catatan',
      initialText: note.content,
    );
    if (text == null || !mounted) return;
    if (text == note.content) return;

    await context.read<NotesProvider>().updateNote(note, text);
    if (!mounted) return;
    _showMessage('Catatan diperbarui');
  }

  Future<void> _deleteNote(RecipeNote note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: const Text(
          'Catatan ini akan dihapus dan tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.sengaSengana,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await context.read<NotesProvider>().deleteNote(note);
    if (!mounted) return;
    _showMessage('Catatan dihapus');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catatan Modifikasi')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addNote,
        backgroundColor: AppColors.sengaSengana,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Catatan baru'),
      ),
      body: Column(
        children: [
          _RecipeStrip(recipe: widget.recipe),
          Expanded(
            child: StreamBuilder<List<RecipeNote>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const StateView.error(
                    message: 'Catatan tidak dapat dimuat.',
                  );
                }
                final notes = snapshot.data;
                if (notes == null) {
                  return const StateView.loading(
                    message: 'Memuat catatan...',
                  );
                }
                if (notes.isEmpty) {
                  return const StateView.empty(
                    icon: Icons.edit_note,
                    message: 'Belum ada catatan.\n'
                        'Catat modifikasimu, misalnya takaran yang kamu '
                        'ubah.',
                  );
                }

                return ListView.separated(
                  // Ruang di bawah agar kartu terakhir tidak tertutup tombol.
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                  itemCount: notes.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    return _NoteCard(
                      note: note,
                      onEdit: () => _editNote(note),
                      onDelete: () => _deleteNote(note),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Ringkasan resep (foto kecil, nama, kategori) di atas daftar catatan.
class _RecipeStrip extends StatelessWidget {
  const _RecipeStrip({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final category = recipe.category.isEmpty
        ? ''
        : RecipeCategory.labelFor(recipe.category);

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: RecipeImage(url: recipe.thumbnail, width: 52, height: 52),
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
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (category.isNotEmpty)
                  Text(
                    category,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.mandarin,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.onEdit,
    required this.onDelete,
  });

  final RecipeNote note;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dates = note.wasEdited
        ? 'Dibuat ${formatDateTime(note.createdAt)}\n'
            'Diubah ${formatDateTime(note.updatedAt)}'
        : 'Dibuat ${formatDateTime(note.createdAt)}';

    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: const Color(0x33000000),
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                note.content,
                style: textTheme.bodyMedium?.copyWith(
                  height: 1.5,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    dates,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Ubah',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEdit,
                ),
                IconButton(
                  tooltip: 'Hapus',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.sengaSengana,
                  ),
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Menampilkan lembar bawah untuk menulis atau mengubah catatan.
/// Mengembalikan isi catatan (sudah dirapikan) atau null bila dibatalkan.
Future<String?> _showNoteEditor(
  BuildContext context, {
  required String title,
  String initialText = '',
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => _NoteEditorSheet(
      title: title,
      initialText: initialText,
    ),
  );
}

class _NoteEditorSheet extends StatefulWidget {
  const _NoteEditorSheet({required this.title, required this.initialText});

  final String title;
  final String initialText;

  @override
  State<_NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends State<_NoteEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.daisyDesi,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _controller,
                autofocus: true,
                minLines: 4,
                maxLines: 8,
                maxLength: Validators.maxNoteLength,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(color: AppColors.textPrimary),
                validator: Validators.note,
                decoration: InputDecoration(
                  hintText: 'Tulis modifikasimu, mis. gula dikurangi jadi '
                      '1 sdm, tambah cabai rawit.',
                  hintStyle: const TextStyle(color: AppColors.textSecondary),
                  filled: true,
                  fillColor: AppColors.vanillaCream,
                  contentPadding: const EdgeInsets.all(16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(
                      color: AppColors.sengaSengana,
                    ),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(
                      color: AppColors.sengaSengana,
                      width: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PillButton(
                      label: 'Simpan',
                      backgroundColor: AppColors.sengaSengana,
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}