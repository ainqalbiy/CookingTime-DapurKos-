import 'package:cookingtime/pages/main_shell.dart';
import 'package:cookingtime/services/recipe_service.dart';
import 'package:cookingtime/services/repository.dart';
import 'package:cookingtime/state/auth_provider.dart';
import 'package:cookingtime/state/favorite_provider.dart';
import 'package:cookingtime/state/navigation_provider.dart';
import 'package:cookingtime/state/notes_provider.dart';
import 'package:cookingtime/state/recipe_provider.dart';
import 'package:cookingtime/storage/database_helper.dart';
import 'package:cookingtime/storage/preferences_helper.dart';
import 'package:cookingtime/theme/app_theme.dart';
import 'package:cookingtime/widgets/pill_button.dart';
import 'package:cookingtime/widgets/popular_recipe_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/helpers/fakes.dart';

/// Menunggu sampai [finder] muncul (operasi database berjalan asinkron).
Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Tidak ditemukan: $finder');
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await waitFor(tester, finder);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('favorit dan catatan tersimpan dari Beranda', (tester) async {
    // Server dan akun ditiru, sedangkan SQLite memakai perangkat asli.
    final service = RecipeService(client: mealClient());
    final database = DatabaseHelper(databasePath: inMemoryDatabasePath);
    final repository = Repository(
      database,
      service,
      firestore: FakeFirestoreService(),
      connectivity: FakeConnectivity(),
    );
    addTearDown(() async {
      repository.dispose();
      await database.close();
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthProvider(FakeAuthService()),
          ),
          ChangeNotifierProvider(
            create: (_) => RecipeProvider(
              service,
              database,
              PreferencesHelper(preferences: FakeSharedPreferences()),
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => FavoriteProvider(repository)..updateUser('u1'),
          ),
          ChangeNotifierProvider(
            create: (_) => NotesProvider(repository)..updateUser('u1'),
          ),
          ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const MainShell()),
      ),
    );

    // Simpan favorit dari Beranda.
    await tapVisible(
      tester,
      find.descendant(
        of: find.byType(PopularRecipeCard),
        matching: find.byIcon(Icons.favorite_border),
      ),
    );

    // Buka dari tab Favorit.
    await tapVisible(tester, find.text('Favorit'));
    await tapVisible(tester, find.text('Ayam Kecap'));

    // Tambah catatan.
    await tapVisible(tester, find.text('Catatan modifikasi'));
    await tapVisible(tester, find.byType(FloatingActionButton));
    await tester.enterText(find.byType(TextFormField), 'Kurangi kecap');
    await tapVisible(tester, find.widgetWithText(PillButton, 'Simpan'));

    await waitFor(tester, find.text('Kurangi kecap'));
    expect((await database.getFavorites('u1')).single.recipeId, '1');
    expect((await database.getNotes('u1')).single.content, 'Kurangi kecap');
  });
}
