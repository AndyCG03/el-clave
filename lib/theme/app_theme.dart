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

  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  /// Construye ambos temas con la misma estructura de componentes para que
  /// las transiciones claro/oscuro interpolen estilos compatibles.
  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final foreground = isDark ? Colors.white : AppColors.charcoal;
    final cardSurface = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF2A2A2A) : const Color(0xFFECECE7);
    final chipBackground = isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF1F1EC);
    final selectedChipColor = isDark
        ? AppColors.limeGreen.withValues(alpha: 0.18)
        : AppColors.electricPurple.withValues(alpha: 0.12);
    final secondaryLabelColor =
        isDark ? AppColors.limeGreen : AppColors.electricPurple;

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: isDark ? AppColors.charcoal : AppColors.warmWhite,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.electricPurple,
        brightness: brightness,
        primary: AppColors.electricPurple,
        secondary: AppColors.limeGreen,
        surface: isDark ? const Color(0xFF1A1A1A) : AppColors.warmWhite,
      ),
    );

    final soraTitles = GoogleFonts.soraTextTheme(base.textTheme);
    final interBody = GoogleFonts.interTextTheme(base.textTheme);
    final buttonTextStyle = GoogleFonts.sora(
      fontWeight: FontWeight.w600,
      fontSize: 15,
    );

    return base.copyWith(
      textTheme: interBody.copyWith(
        displayLarge: soraTitles.displayLarge
            ?.copyWith(fontWeight: FontWeight.w700, color: foreground),
        displayMedium: soraTitles.displayMedium
            ?.copyWith(fontWeight: FontWeight.w700, color: foreground),
        headlineLarge: soraTitles.headlineLarge
            ?.copyWith(fontWeight: FontWeight.w700, color: foreground),
        headlineMedium: soraTitles.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w700, color: foreground),
        headlineSmall: soraTitles.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w600, color: foreground),
        titleLarge: soraTitles.titleLarge
            ?.copyWith(fontWeight: FontWeight.w600, color: foreground),
        titleMedium: soraTitles.titleMedium
            ?.copyWith(fontWeight: FontWeight.w600, color: foreground),
        bodyLarge: interBody.bodyLarge?.copyWith(color: foreground),
        bodyMedium: interBody.bodyMedium?.copyWith(color: foreground),
        bodySmall: interBody.bodySmall?.copyWith(color: AppColors.gray),
        labelLarge: interBody.labelLarge
            ?.copyWith(fontWeight: FontWeight.w600, color: foreground),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? AppColors.charcoal : AppColors.warmWhite,
        foregroundColor: foreground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: cardBorder),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor:
              isDark ? AppColors.limeGreen : AppColors.electricPurple,
          foregroundColor: isDark ? AppColors.charcoal : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: buttonTextStyle,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground,
          side: BorderSide(
            color: isDark ? const Color(0xFF3A3A3A) : const Color(0xFFDADAD3),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: buttonTextStyle,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: chipBackground,
        selectedColor: selectedChipColor,
        labelStyle: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
        secondaryLabelStyle: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: secondaryLabelColor,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(100),
          side: BorderSide.none,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: cardSurface,
        selectedItemColor:
            isDark ? AppColors.limeGreen : AppColors.electricPurple,
        unselectedItemColor: AppColors.gray,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }
}
