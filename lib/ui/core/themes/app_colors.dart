import 'package:flutter/material.dart';

/// Design tokens for the ARSITA color palette (from `.agents/Design/foundations.md`).
abstract final class AppColors {
  // Brand browns
  static const Color primary = Color(0xFF7A3B12);
  static const Color primaryDark = Color(0xFF5A2D12);
  static const Color accentEnd = Color(0xFFA16207);
  static const Color accentWarmEnd = Color(0xFFA14D09);
  static const Color headerNavBase = Color(0xFF793B02);
  static const Color avatarBorder = Color(0xFF9B5A2D);

  // Body & muted ink
  static const Color bodyInk = Color(0xFF4B2A16);
  static const Color bodyInkAlt = Color(0xFF432916);
  static const Color bodyDark = Color(0xFF392B20);
  static const Color mutedText = Color(0xFF9A7256);
  static const Color mutedWarm = Color(0xFF62462F);
  static const Color mutedBrown = Color(0xFF806650);
  static const Color quoteText = Color(0xFF68310F);

  // Borders & surfaces
  static const Color fieldBorder = Color(0xFFDDC9B7);
  static const Color softBorder = Color(0xFFEAD8C7);
  static const Color quoteBorder = Color(0xFFEAD3C1);
  static const Color softFill = Color(0xFFF7F1EB);
  static const Color softFillAlt = Color(0xFFEFE7DF);
  static const Color surfaceWarm = Color(0xFFFFFAF5);
  static const Color surfaceCream = Color(0xFFFFF8F1);
  static const Color surfaceCardEnd = Color(0xFFFFF7EF);
  static const Color surfaceQuoteEnd = Color(0xFFFFF3EA);
  static const Color navDivider = Color(0xFFDDDDDD);

  // Status & actions
  static const Color successStart = Color(0xFF15803D);
  static const Color successEnd = Color(0xFF22C55E);
  static const Color lateStart = Color(0xFFC2410C);
  static const Color lateEnd = Color(0xFFFB923C);
  static const Color incompleteStart = Color(0xFF1D4ED8);
  static const Color incompleteEnd = Color(0xFF3B82F6);
  static const Color warningStart = Color(0xFFD97706);
  static const Color warningEnd = Color(0xFFF59B0B);
  static const Color destructiveStart = Color(0xFF991B1B);
  static const Color destructiveEnd = Color(0xFFEF4444);
  static const Color sundayRed = Color(0xFFDC2626);
  static const Color holidayRose = Color(0xFFBE123C);
  static const Color scanStartGreen = Color(0xFF008000);
  static const Color scanStopRed = Color(0xFFFF0000);
  static const Color disabledGrey = Color(0xFF808080);

  // Tiles & alerts
  static const Color masukTileBg = Color(0xFFECFDF5);
  static const Color pulangTileBg = Color(0xFFEFF6FF);
  static const Color amberCardBg = Color(0xFFFFFBEB);
  static const Color amberText = Color(0xFF8A4308);
  static const Color infoBlue = Color(0xFF007BFF);
  static const Color toastSuccess = Color(0xFF28A745);
  static const Color toastError = Color(0xFFDC3545);

  // Login palette
  static const Color loginBadgeStart = Color(0xFF8B5E3C);
  static const Color loginBadgeEnd = Color(0xFFA47148);
  static const Color loginLoader = Color(0xFF2563EB);
  static const Color loginSubtitle = Color(0xFF555555);
  static const Color loginPrompt = Color(0xFF222222);
  static const Color loginFieldBg = Color(0xFFF7F9FC);
  static const Color loginFieldBorder = Color(0xFFE6E9EF);
  static const Color loginKeyBorder = Color(0xFFE0E6F0);
  static const Color loginKeyText = Color(0xFF111111);

  // Overlays & camera scanner
  static const Color scrim = Color(0xB823140C);
  static const Color scannerSurface = Color(0xFF080808);
  static const Color scannerCard = Color(0xB8140E0A);
  static const Color scannerFeedbackCard = Color(0xE019120D);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, accentEnd],
  );

  static const LinearGradient dialogHeaderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDark, primary],
  );

  static const LinearGradient successGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [successStart, successEnd],
  );

  static const LinearGradient destructiveGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [destructiveStart, destructiveEnd],
  );

  static const LinearGradient warningGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [warningStart, warningEnd],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Colors.white, surfaceCardEnd],
  );

  static const LinearGradient quoteGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [surfaceWarm, surfaceQuoteEnd],
  );

  static const LinearGradient loginBadgeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [loginBadgeStart, loginBadgeEnd],
  );

  // Leave-type gradients (from Design/03-riwayat/calendar.md)
  static const LinearGradient leaveTahunan = LinearGradient(
    colors: [Color(0xFFD97706), Color(0xFFFDE047)],
  );
  static const LinearGradient leaveMelahirkan = LinearGradient(
    colors: [Color(0xFFBE185D), Color(0xFFF9A8D4)],
  );
  static const LinearGradient leaveSakit = LinearGradient(
    colors: [Color(0xFF991B1B), Color(0xFFFCA5A5)],
  );
  static const LinearGradient leaveIzin = LinearGradient(
    colors: [Color(0xFF1E40AF), Color(0xFF93C5FD)],
  );
  static const LinearGradient leaveHaji = LinearGradient(
    colors: [Color(0xFF047857), Color(0xFF6EE7B7)],
  );
  static const LinearGradient leaveUmroh = LinearGradient(
    colors: [Color(0xFF6D28D9), Color(0xFFC4B5FD)],
  );
  static const LinearGradient leaveDinasLuar = LinearGradient(
    colors: [Color(0xFF0369A1), Color(0xFF67E8F9)],
  );
  static const LinearGradient leaveOther = LinearGradient(
    colors: [Color(0xFF475569), Color(0xFFCBD5E1)],
  );
}
