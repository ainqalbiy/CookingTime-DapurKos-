import 'package:flutter/material.dart';

import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DapurKosApp());
}

class DapurKosApp extends StatelessWidget {
  const DapurKosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DapurKos',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      home: const _FoundationPage(),
    );
  }
}

/// Halaman uji fondasi (Tahap 1). Akan diganti AuthGate pada Tahap 2.
class _FoundationPage extends StatelessWidget {
  const _FoundationPage();

  static const List<(String, Color)> _palette = [
    ('Senga Sengana', AppColors.sengaSengana),
    ('Mandarin', AppColors.mandarin),
    ('Daisy Desi', AppColors.daisyDesi),
    ('Vanilla Cream', AppColors.vanillaCream),
    ('Kiwi Colada', AppColors.kiwiColada),
    ('Tropicana', AppColors.tropicana),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('DapurKos')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DapurKos',
                style: textTheme.headlineMedium?.copyWith(
                  color: AppColors.sengaSengana,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Katalog resep masakan hemat',
                style: textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              Text('Palet warna', style: textTheme.titleMedium),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final item in _palette)
                    SizedBox(
                      width: 88,
                      child: Column(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: item.$2,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.textSecondary,
                                width: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.$1,
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Uji font Poppins', style: textTheme.titleMedium),
              const SizedBox(height: 8),
              const Text(
                'Regular 400: Nasi goreng telur',
                style: TextStyle(fontWeight: FontWeight.w400),
              ),
              const Text(
                'Medium 500: Nasi goreng telur',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const Text(
                'SemiBold 600: Nasi goreng telur',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const Text(
                'Bold 700: Nasi goreng telur',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {},
                      child: const Text('Tombol Utama'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {},
                      child: const Text('Tombol Sekunder'),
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