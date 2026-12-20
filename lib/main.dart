import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'auth_gate.dart';
import 'firebase_options.dart';
import 'services/firebase_service.dart';
import 'services/recipe_service.dart';
import 'services/repository.dart';
import 'state/auth_provider.dart';
import 'state/favorite_provider.dart';
import 'state/navigation_provider.dart';
import 'state/notes_provider.dart';
import 'state/recipe_provider.dart';
import 'storage/database_helper.dart';
import 'storage/preferences_helper.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const CookingTimeApp());
}

class CookingTimeApp extends StatelessWidget {
  const CookingTimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppFirebaseService>(create: (_) => AppFirebaseService()),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) =>
              AuthProvider(context.read<AppFirebaseService>()),
        ),
        Provider<RecipeService>(
          create: (_) => RecipeService(),
          dispose: (_, service) => service.dispose(),
        ),
        Provider<DatabaseHelper>(
          create: (_) => DatabaseHelper(),
          dispose: (_, database) => database.close(),
        ),
        Provider<PreferencesHelper>(create: (_) => PreferencesHelper()),
        Provider<Repository>(
          create: (context) => Repository(
            context.read<DatabaseHelper>(),
            context.read<RecipeService>(),
          ),
          dispose: (_, repository) => repository.dispose(),
        ),
        ChangeNotifierProvider<RecipeProvider>(
          create: (context) => RecipeProvider(
            context.read<RecipeService>(),
            context.read<DatabaseHelper>(),
            context.read<PreferencesHelper>(),
          ),
        ),
        // Favorit dan catatan mengikuti akun yang sedang login.
        ChangeNotifierProxyProvider<AuthProvider, FavoriteProvider>(
          create: (context) => FavoriteProvider(context.read<Repository>())
            ..updateUser(context.read<AuthProvider>().uid),
          update: (context, auth, favorites) {
            final provider =
                favorites ?? FavoriteProvider(context.read<Repository>());
            provider.updateUser(auth.uid);
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, NotesProvider>(
          create: (context) => NotesProvider(context.read<Repository>())
            ..updateUser(context.read<AuthProvider>().uid),
          update: (context, auth, notes) {
            final provider = notes ?? NotesProvider(context.read<Repository>());
            provider.updateUser(auth.uid);
            return provider;
          },
        ),
        ChangeNotifierProvider<NavigationProvider>(
          create: (_) => NavigationProvider(),
        ),
      ],
      child: MaterialApp(
        title: 'CookingTime',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        home: const AuthGate(),
      ),
    );
  }
}