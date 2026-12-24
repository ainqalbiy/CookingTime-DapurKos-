import 'package:cookingtime/models/favorite.dart';
import 'package:cookingtime/models/recipe.dart';
import 'package:cookingtime/pages/detail_page.dart';
import 'package:cookingtime/pages/login_page.dart';
import 'package:cookingtime/pages/welcome_page.dart';
import 'package:cookingtime/services/recipe_service.dart';
import 'package:cookingtime/state/auth_provider.dart';
import 'package:cookingtime/state/favorite_provider.dart';
import 'package:cookingtime/state/notes_provider.dart';
import 'package:cookingtime/widgets/pill_button.dart';
import 'package:cookingtime/widgets/recipe_card.dart';
import 'package:cookingtime/widgets/state_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/fakes.dart';

Widget app(Widget home) => MaterialApp(home: home);

void main() {
  testWidgets('StateView error menampilkan tombol Coba lagi', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: StateView.fromError(
            const RecipeApiException(RecipeErrorKind.network, 'x'),
            onRetry: () => retried = true,
          ),
        ),
      ),
    );

    expect(find.textContaining('Tidak ada koneksi'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    expect(retried, isTrue);
  });

  testWidgets('RecipeCard menampilkan nama dan tombol favorit', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 170,
              height: 220,
              child: RecipeCard(
                recipe: sampleRecipe,
                onFavoriteTap: () => tapped = true,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Ayam Kecap'), findsOneWidget);
    expect(find.text('Makan Malam'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.favorite_border));
    expect(tapped, isTrue);
  });

  testWidgets('form Masuk menolak input kosong', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(FakeAuthService()),
        child: app(const LoginPage()),
      ),
    );
    final button = find.widgetWithText(PillButton, 'Masuk');

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    expect(find.text('Email tidak boleh kosong'), findsOneWidget);
    expect(find.text('Kata sandi tidak boleh kosong'), findsOneWidget);
  });

  testWidgets('detail favorit tampil lengkap tanpa API', (tester) async {
    final time = DateTime(2026);
    final repository = FakeFavoritesRepository([
      Favorite(
        userId: 'u1',
        recipe: sampleRecipe,
        savedAt: time,
        updatedAt: time,
      ),
    ]);
    final favorites = FavoriteProvider(repository)..updateUser('u1');
    await tester.pump();

    // RecipeProvider sengaja tidak disediakan: halaman tidak boleh
    // memintanya bila resep lengkap sudah tersimpan.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<FavoriteProvider>.value(value: favorites),
          ChangeNotifierProvider<NotesProvider>(
            create: (_) => NotesProvider(repository),
          ),
        ],
        child: app(
          const DetailPage(recipe: Recipe(id: '1', name: 'Ayam Kecap')),
        ),
      ),
    );
    await tester.pump();

    // Tab Bahan terbuka lebih dulu; pindah ke tab Langkah.
    expect(find.text('Kecap'), findsOneWidget);
    await tester.ensureVisible(find.text('Langkah'));
    await tester.pump();
    await tester.tap(find.text('Langkah'));
    await tester.pump();

    expect(find.text('Tumis bawang'), findsOneWidget);
  });

  testWidgets('Welcome tidak overflow pada layar mendatar', (tester) async {
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(const WelcomePage()));

    expect(tester.takeException(), isNull);
  });
}
