
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/database/hive_database.dart';
import 'features/contacts/presentation/screens/contacts_screen.dart';

const Color sageGreen = Color(0xFF315C50);
const Color warmCoral = Color(0xFFE99578);
const Color softBackground = Color(0xFFEEF2EA);
const Color darkText = Color(0xFF26332E);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await HiveDatabase.init();

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: sageGreen,
      brightness: Brightness.light,
    ).copyWith(
      primary: sageGreen,
      secondary: warmCoral,
      surface: Colors.white,
      onSurface: darkText,
      primaryContainer: const Color(0xFFDCE9DF),
      onPrimaryContainer: sageGreen,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Contacts Manager',

      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: colorScheme,

        scaffoldBackgroundColor: softBackground,

        appBarTheme: const AppBarTheme(
          backgroundColor: softBackground,
          foregroundColor: darkText,
          elevation: 0,
          centerTitle: false,
        ),

        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 2,
          shadowColor: sageGreen.withValues(alpha: 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          margin: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 7,
          ),
        ),

        floatingActionButtonTheme:
        const FloatingActionButtonThemeData(
          backgroundColor: sageGreen,
          foregroundColor: Colors.white,
          elevation: 4,
          shape: StadiumBorder(),
        ),

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          hintStyle: const TextStyle(
            color: Color(0xFF89948D),
          ),
          prefixIconColor: sageGreen,
          suffixIconColor: sageGreen,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: Color(0xFFE1E8DF),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: sageGreen,
              width: 1.5,
            ),
          ),
        ),

        snackBarTheme: SnackBarThemeData(
          backgroundColor: sageGreen,
          contentTextStyle: const TextStyle(
            color: Colors.white,
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),

        textTheme: const TextTheme(
          titleLarge: TextStyle(
            color: darkText,
            fontWeight: FontWeight.bold,
          ),
          titleMedium: TextStyle(
            color: darkText,
            fontWeight: FontWeight.w600,
          ),
          bodyMedium: TextStyle(
            color: darkText,
          ),
        ),
      ),

      home: const ContactsScreen(),
    );
  }
}
