import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Paleta oficial de El Clave.
/// IMPORTANTE: no introducir colores adicionales ni gradientes.
class AppColors {
  AppColors._();

  // NOTA: se mantiene el nombre "electricPurple" por compatibilidad con
  // el resto del código (todas las pantallas ya referencian esta
  // constante), pero el valor ahora es negro — la paleta de marca pasó
  // a ser negro + verde lima, sin morado.
  static const Color electricPurple = Color(0xFF111111);
  static const Color limeGreen = Color(0xFFB8F34A);
  static const Color charcoal = Color(0xFF111111);
  static const Color warmWhite = Color(0xFFF8F8F5);
  static const Color gray = Color(0xFF6B7280);

  // Estados de disponibilidad
  static const Color available = limeGreen;
  static const Color partial = Color(0xFFF5B400); // ámbar neutro, uso puntual
  static const Color unavailable = Color(0xFFE5484D);
  static const Color unknown = gray;
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.warmWhite,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.electricPurple,
        brightness: Brightness.light,
        primary: AppColors.electricPurple,
        secondary: AppColors.limeGreen,
        surface: AppColors.warmWhite,
      ),
    );

    final soraTitles = GoogleFonts.soraTextTheme(base.textTheme);
    final interBody = GoogleFonts.interTextTheme(base.textTheme);

    return base.copyWith(
      textTheme: interBody.copyWith(
        displayLarge: soraTitles.displayLarge?.copyWith(
            fontWeight: FontWeight.w700, color: AppColors.charcoal),
        displayMedium: soraTitles.displayMedium?.copyWith(
            fontWeight: FontWeight.w700, color: AppColors.charcoal),
        headlineLarge: soraTitles.headlineLarge?.copyWith(
            fontWeight: FontWeight.w700, color: AppColors.charcoal),
        headlineMedium: soraTitles.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700, color: AppColors.charcoal),
        headlineSmall: soraTitles.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600, color: AppColors.charcoal),
        titleLarge: soraTitles.titleLarge?.copyWith(
            fontWeight: FontWeight.w600, color: AppColors.charcoal),
        titleMedium: soraTitles.titleMedium?.copyWith(
            fontWeight: FontWeight.w600, color: AppColors.charcoal),
        bodyLarge: interBody.bodyLarge?.copyWith(color: AppColors.charcoal),
        bodyMedium: interBody.bodyMedium?.copyWith(color: AppColors.charcoal),
        bodySmall: interBody.bodySmall?.copyWith(color: AppColors.gray),
        labelLarge: interBody.labelLarge?.copyWith(
            fontWeight: FontWeight.w600, color: AppColors.charcoal),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.warmWhite,
        foregroundColor: AppColors.charcoal,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFECECE7)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.electricPurple,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.sora(
              fontWeight: FontWeight.w600, fontSize: 15),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.charcoal,
          side: const BorderSide(color: Color(0xFFDADAD3)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.sora(
              fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFFF1F1EC),
        selectedColor: AppColors.electricPurple.withValues(alpha: 0.12),
        labelStyle: GoogleFonts.inter(
            fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.charcoal),
        secondaryLabelStyle: GoogleFonts.inter(
            fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.electricPurple),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(100),
          side: BorderSide.none,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.electricPurple,
        unselectedItemColor: AppColors.gray,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }

  /// Variante oscura. Reutiliza la misma paleta de marca, invirtiendo
  /// solo fondos/superficies para mantener consistencia visual.
  static ThemeData get dark {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.charcoal,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.electricPurple,
        brightness: Brightness.dark,
        primary: AppColors.electricPurple,
        secondary: AppColors.limeGreen,
        surface: const Color(0xFF1A1A1A),
      ),
    );

    final soraTitles = GoogleFonts.soraTextTheme(base.textTheme);
    final interBody = GoogleFonts.interTextTheme(base.textTheme);

    return base.copyWith(
      textTheme: interBody.copyWith(
        displayLarge: soraTitles.displayLarge
            ?.copyWith(fontWeight: FontWeight.w700, color: Colors.white),
        displayMedium: soraTitles.displayMedium
            ?.copyWith(fontWeight: FontWeight.w700, color: Colors.white),
        headlineLarge: soraTitles.headlineLarge
            ?.copyWith(fontWeight: FontWeight.w700, color: Colors.white),
        headlineMedium: soraTitles.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w700, color: Colors.white),
        headlineSmall: soraTitles.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
        titleLarge: soraTitles.titleLarge
            ?.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
        titleMedium: soraTitles.titleMedium
            ?.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
        bodyLarge: interBody.bodyLarge?.copyWith(color: Colors.white),
        bodyMedium: interBody.bodyMedium?.copyWith(color: Colors.white),
        bodySmall: interBody.bodySmall?.copyWith(color: AppColors.gray),
        labelLarge: interBody.labelLarge
            ?.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.charcoal,
        foregroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1A1A1A),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF2A2A2A)),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xFF1A1A1A),
        selectedItemColor: AppColors.limeGreen,
        unselectedItemColor: AppColors.gray,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }
}
