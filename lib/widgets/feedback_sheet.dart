import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/recipe_feedback.dart';
import '../state/feedback_provider.dart';
import '../theme/app_colors.dart';
import '../utils/validators.dart';
import 'pill_button.dart';
import 'state_view.dart';

/// Menampilkan lembar bawah untuk mengirim masukan.
Future<void> showFeedbackSheet(BuildContext context) {
  // Selalu mulai dari form kosong.
  context.read<FeedbackProvider>().reset();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => const _FeedbackSheet(),
  );
}

class _FeedbackSheet extends StatefulWidget {
  const _FeedbackSheet();

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  final _formKey = GlobalKey<FormState>();
  final _recipeController = TextEditingController();
  final _messageController = TextEditingController();

  // State lokal form (bukan state bersama).
  int _rating = 0;
  bool _ratingMissing = false;

  @override
  void dispose() {
    _recipeController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _submit() {
    final valid = _formKey.currentState!.validate();
    final hasRating = _rating > 0;
    setState(() => _ratingMissing = !hasRating);
    if (!valid || !hasRating) return;

    context.read<FeedbackProvider>().submit(
          RecipeFeedback(
            message: _messageController.text.trim(),
            rating: _rating,
            recipeName: _recipeController.text.trim(),
          ),
        );
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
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
        borderSide: const BorderSide(color: AppColors.sengaSengana),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: AppColors.sengaSengana, width: 2),
      ),
    );
  }

  List<Widget> _formChildren(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return [
      Text(
        'Kirim masukan',
        style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 4),
      Text(
        'Ceritakan pengalamanmu memakai CookingTime atau resep tertentu.',
        style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
      ),
      const SizedBox(height: 16),
      Text(
        'Penilaian',
        style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      Row(
        children: [
          for (var i = 1; i <= 5; i++)
            IconButton(
              tooltip: '$i bintang',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: Icon(
                i <= _rating ? Icons.star : Icons.star_border,
                size: 32,
                color: AppColors.mandarin,
              ),
              onPressed: () => setState(() {
                _rating = i;
                _ratingMissing = false;
              }),
            ),
        ],
      ),
      if (_ratingMissing)
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Pilih penilaian terlebih dahulu',
            style: TextStyle(fontSize: 12, color: AppColors.sengaSengana),
          ),
        ),
      const SizedBox(height: 8),
      Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _recipeController,
              maxLength: 60,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: _decoration('Nama resep (opsional)'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _messageController,
              minLines: 4,
              maxLines: 8,
              maxLength: Validators.maxFeedbackLength,
              textCapitalization: TextCapitalization.sentences,
              validator: Validators.feedbackMessage,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: _decoration('Tulis masukanmu di sini...'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      PillButton(
        label: 'Kirim',
        icon: Icons.send,
        backgroundColor: AppColors.sengaSengana,
        onPressed: _submit,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final submission = context.watch<FeedbackProvider>().submission;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + bottomInset),
      child: SingleChildScrollView(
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
            if (submission == null)
              ..._formChildren(context)
            else
              _StatusView(submission: submission),
          ],
        ),
      ),
    );
  }
}

/// Status pengiriman: loading, gagal (dengan "Coba lagi"), atau sukses.
class _StatusView extends StatelessWidget {
  const _StatusView({required this.submission});

  final Future<FeedbackReceipt> submission;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<FeedbackProvider>();

    return FutureBuilder<FeedbackReceipt>(
      future: submission,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 240,
            child: StateView.loading(message: 'Mengirim masukan...'),
          );
        }

        if (snapshot.hasError) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 300,
                child: StateView.fromError(
                  snapshot.error!,
                  onRetry: provider.retry,
                ),
              ),
              TextButton(
                onPressed: provider.reset,
                child: const Text('Ubah masukan'),
              ),
            ],
          );
        }

        final receipt = snapshot.data;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            const Icon(
              Icons.check_circle,
              size: 64,
              color: AppColors.tropicana,
            ),
            const SizedBox(height: 12),
            Text(
              'Terima kasih!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Masukanmu sudah terkirim.\n'
              'Nomor referensi: ${receipt?.id ?? '-'}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
            ),
            const SizedBox(height: 24),
            PillButton(
              label: 'Tutup',
              backgroundColor: AppColors.sengaSengana,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }
}