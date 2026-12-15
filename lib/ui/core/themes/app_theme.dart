import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Theme extension storing ARSITA brand gradients, radii, shadows, and inks.
@immutable
class ArsitaTheme extends ThemeExtension<ArsitaTheme> {
  const ArsitaTheme({
    required this.primaryGradient,
    required this.dialogHeaderGradient,
    required this.successGradient,
    required this.destructiveGradient,
    required this.warningGradient,
    required this.cardGradient,
    required this.quoteGradient,
    required this.dialogRadius,
    required this.cardRadius,
    required this.buttonRadius,
    required this.fieldRadius,
    required this.cardShadow,
    required this.dialogShadow,
    required this.buttonShadow,
    required this.scrimColor,
  });

  final LinearGradient primaryGradient;
  final LinearGradient dialogHeaderGradient;
  final LinearGradient successGradient;
  final LinearGradient destructiveGradient;
  final LinearGradient warningGradient;
  final LinearGradient cardGradient;
  final LinearGradient quoteGradient;
  final double dialogRadius;
  final double cardRadius;
  final double buttonRadius;
  final double fieldRadius;
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> dialogShadow;
  final List<BoxShadow> buttonShadow;
  final Color scrimColor;

  static const ArsitaTheme standard = ArsitaTheme(
    primaryGradient: AppColors.primaryGradient,
    dialogHeaderGradient: AppColors.dialogHeaderGradient,
    successGradient: AppColors.successGradient,
    destructiveGradient: AppColors.destructiveGradient,
    warningGradient: AppColors.warningGradient,
    cardGradient: AppColors.cardGradient,
    quoteGradient: AppColors.quoteGradient,
    dialogRadius: 20,
    cardRadius: 18,
    buttonRadius: 14,
    fieldRadius: 12,
    cardShadow: [
      BoxShadow(color: Color(0x145A2D12), blurRadius: 14, offset: Offset(0, 5)),
    ],
    dialogShadow: [
      BoxShadow(
        color: Color(0x40331C0D),
        blurRadius: 32,
        offset: Offset(0, 14),
      ),
    ],
    buttonShadow: [
      BoxShadow(color: Color(0x295A2D12), blurRadius: 16, offset: Offset(0, 7)),
    ],
    scrimColor: AppColors.scrim,
  );

  @override
  ArsitaTheme copyWith({
    LinearGradient? primaryGradient,
    LinearGradient? dialogHeaderGradient,
    LinearGradient? successGradient,
    LinearGradient? destructiveGradient,
    LinearGradient? warningGradient,
    LinearGradient? cardGradient,
    LinearGradient? quoteGradient,
    double? dialogRadius,
    double? cardRadius,
    double? buttonRadius,
    double? fieldRadius,
    List<BoxShadow>? cardShadow,
    List<BoxShadow>? dialogShadow,
    List<BoxShadow>? buttonShadow,
    Color? scrimColor,
  }) {
    return ArsitaTheme(
      primaryGradient: primaryGradient ?? this.primaryGradient,
      dialogHeaderGradient: dialogHeaderGradient ?? this.dialogHeaderGradient,
      successGradient: successGradient ?? this.successGradient,
      destructiveGradient: destructiveGradient ?? this.destructiveGradient,
      warningGradient: warningGradient ?? this.warningGradient,
      cardGradient: cardGradient ?? this.cardGradient,
      quoteGradient: quoteGradient ?? this.quoteGradient,
      dialogRadius: dialogRadius ?? this.dialogRadius,
      cardRadius: cardRadius ?? this.cardRadius,
      buttonRadius: buttonRadius ?? this.buttonRadius,
      fieldRadius: fieldRadius ?? this.fieldRadius,
      cardShadow: cardShadow ?? this.cardShadow,
      dialogShadow: dialogShadow ?? this.dialogShadow,
      buttonShadow: buttonShadow ?? this.buttonShadow,
      scrimColor: scrimColor ?? this.scrimColor,
    );
  }

  @override
  ArsitaTheme lerp(covariant ThemeExtension<ArsitaTheme>? other, double t) {
    if (other is! ArsitaTheme) return this;
    return t < 0.5 ? this : other;
  }
}

/// Application Material 3 light-only theme using bundled Inter typography.
abstract final class AppTheme {
  static const String fontFamily = 'Inter';

  static final ColorScheme _lightScheme = const ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.softFill,
    onPrimaryContainer: AppColors.primaryDark,
    secondary: AppColors.accentEnd,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.softFillAlt,
    onSecondaryContainer: AppColors.bodyInk,
    surface: Colors.white,
    onSurface: AppColors.bodyDark,
    surfaceContainerHighest: AppColors.softFill,
    onSurfaceVariant: AppColors.mutedWarm,
    outline: AppColors.fieldBorder,
    outlineVariant: AppColors.softBorder,
    error: AppColors.destructiveStart,
    onError: Colors.white,
    errorContainer: Color(0xFFFEE2E2),
    onErrorContainer: AppColors.destructiveStart,
  );

  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    brightness: Brightness.light,
    colorScheme: _lightScheme,
    scaffoldBackgroundColor: Colors.white,
    extensions: const [ArsitaTheme.standard],
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.headerNavBase,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w900,
        color: AppColors.primaryDark,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w900,
        color: AppColors.primaryDark,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.bodyInk,
      ),
      bodyLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.bodyInk,
      ),
      bodyMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.bodyInkAlt,
      ),
      labelLarge: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.primaryDark,
      ),
      labelMedium: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.mutedText,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceWarm,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.fieldBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.fieldBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),
  );
}
