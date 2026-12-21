import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'auth_gate.dart';
import 'firebase_options.dart';
import 'services/firebase_service.dart';
import 'services/firestore_service.dart';
import 'services/messaging_service.dart';
import 'services/recipe_service.dart';
import 'services/repository.dart';
import 'state/auth_provider.dart';
import 'state/favorite_provider.dart';
import 'state/feedback_provider.dart';
import 'state/navigation_provider.dart';
import 'state/notes_provider.dart';
import 'state/notification_provider.dart';
import 'state/recipe_provider.dart';
import 'state/sync_provider.dart';
import 'state/theme_provider.dart';
import 'storage/database_helper.dart';
import 'storage/preferences_helper.dart';
import 'theme/app_theme.dart';
import 'widgets/notification_banner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Penangan pesan saat aplikasi di latar belakang atau tertutup.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Tema dibaca sebelum tampilan pertama agar layar tidak berkedip.
  final preferences = PreferencesHelper();
  final themeName = await preferences.getThemeName();

  runApp(
    CookingTimeApp(
      preferences: preferences,
      initialThemeMode: ThemeProvider.modeFromName(themeName),
    ),
  );
}

class CookingTimeApp extends StatelessWidget {
  const CookingTimeApp({
    super.key,
    required this.preferences,
    required this.initialThemeMode,
  });

  final PreferencesHelper preferences;
  final ThemeMode initialThemeMode;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppFirebaseService>(create: (_) => AppFirebaseService()),
        Provider<AppFirestoreService>(create: (_) => AppFirestoreService()),
        Provider<AppMessagingService>(create: (_) => AppMessagingService()),
        Provider<Connectivity>(create: (_) => Connectivity()),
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
        Provider<PreferencesHelper>.value(value: preferences),
        Provider<Repository>(
          create: (context) => Repository(
            context.read<DatabaseHelper>(),
            context.read<RecipeService>(),
            firestore: context.read<AppFirestoreService>(),
            connectivity: context.read<Connectivity>(),
          ),
          dispose: (_, repository) => repository.dispose(),
        ),
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(
            preferences,
            initialMode: initialThemeMode,
          ),
        ),
        ChangeNotifierProvider<RecipeProvider>(
          create: (context) => RecipeProvider(
            context.read<RecipeService>(),
            context.read<DatabaseHelper>(),
            context.read<PreferencesHelper>(),
          ),
        ),
        ChangeNotifierProvider<FeedbackProvider>(
          create: (context) => FeedbackProvider(context.read<RecipeService>()),
        ),
        // Favorit, catatan, sinkronisasi, dan notifikasi mengikuti akun yang
        // sedang login.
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
        // lazy: false agar sinkronisasi mulai tepat setelah login, bukan
        // saat halaman Profil pertama kali dibuka.
        ChangeNotifierProxyProvider<AuthProvider, SyncProvider>(
          lazy: false,
          create: (context) => SyncProvider(context.read<Repository>())
            ..updateUser(context.read<AuthProvider>().uid),
          update: (context, auth, sync) {
            final provider = sync ?? SyncProvider(context.read<Repository>());
            provider.updateUser(auth.uid);
            return provider;
          },
        ),
        // lazy: false agar pendengar pesan aktif sejak aplikasi dibuka.
        ChangeNotifierProxyProvider<AuthProvider, NotificationProvider>(
          lazy: false,
          create: (context) => NotificationProvider(
            context.read<AppMessagingService>(),
            context.read<AppFirestoreService>(),
          )..updateUser(context.read<AuthProvider>().uid),
          update: (context, auth, notifications) {
            final provider = notifications ??
                NotificationProvider(
                  context.read<AppMessagingService>(),
                  context.read<AppFirestoreService>(),
                );
            provider.updateUser(auth.uid);
            return provider;
          },
        ),
        ChangeNotifierProvider<NavigationProvider>(
          create: (_) => NavigationProvider(),
        ),
      ],
      // Hanya themeMode yang diamati, sehingga MaterialApp tidak dibangun
      // ulang oleh perubahan state lain.
      child: Selector<ThemeProvider, ThemeMode>(
        selector: (context, theme) => theme.themeMode,
        builder: (context, themeMode, child) {
          return MaterialApp(
            title: 'CookingTime',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            // Banner untuk notifikasi yang masuk saat aplikasi terbuka.
            builder: (context, child) => ForegroundNotificationBanner(
              child: child ?? const SizedBox.shrink(),
            ),
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}