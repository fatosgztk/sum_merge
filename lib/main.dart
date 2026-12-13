import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'game/sound_fx.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SoundFx.instance.init()); // sesler arka planda hazırlanır
  runApp(const SumMergeApp());
}

class SumMergeApp extends StatelessWidget {
  const SumMergeApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Yuvarlak, oyunsu yazı tipi (ilk açılışta internetten indirilir).
    final font = GoogleFonts.fredoka();
    return MaterialApp(
      title: 'Mergemallow',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFFF5FA2),
        brightness: Brightness.light,
        fontFamily: font.fontFamily,
        textTheme: GoogleFonts.fredokaTextTheme(),
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          foregroundColor: Colors.white,
        ),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
