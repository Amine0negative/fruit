import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/home/premium_home_screen.dart';
import 'services/auth_service.dart';
import 'services/firebase_service.dart';
import 'services/app_state_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    print('✓ Firebase initialized');
  } catch (e) {
    print('⚠ Firebase not configured: $e');
    print('⚠ App will run in limited mode (no auth/history)');
  }
  runApp(const SmartFruitApp());
}

class SmartFruitApp extends StatelessWidget {
  const SmartFruitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => FirebaseService()),
        ChangeNotifierProvider(create: (_) => AppStateService()),
      ],
      child: MaterialApp(
        title: 'SmartFruit',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.green,
          primaryColor: AppTheme.primaryGreen,
          scaffoldBackgroundColor: AppTheme.backgroundLight,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppTheme.primaryGreen,
            brightness: Brightness.light,
            primary: AppTheme.primaryGreen,
            secondary: AppTheme.accentOrange,
          ),
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: AppTheme.textPrimary,
            titleTextStyle: AppTheme.heading2,
          ),
          cardTheme: CardThemeData(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingL,
                vertical: AppTheme.spacingM,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              ),
            ),
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // Check if Firebase is initialized
    try {
      Firebase.app();
      // Firebase is initialized - use normal auth flow
      return StreamBuilder(
        stream: Provider.of<AuthService>(context).authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasData) {
            return const PremiumHomeScreen();
          }
          return const AuthScreen();
        },
      );
    } catch (e) {
      // Firebase not configured - skip auth and go directly to home
      print('⚠ Firebase not configured - skipping authentication');
      return const PremiumHomeScreen();
    }
  }
}

