import 'package:flutter/material.dart';

/// Central color palette for Daylee.
/// All colors used across the app must come from here — no hardcoded colors.
///
/// "Daylight" system — a warm, editorial, quiet-luxury palette: cream paper,
/// deep pine green, muted sunrise gold and warm ink. Tied to the DayLee mark
/// (a sunrise over green hills). Professional, calm, not loud.
class AppColors {
  AppColors._();

  // ── Core Brand ─────────────────────────────────────────────
  /// Deep forest green — the brand anchor, used for the hero + logo only
  /// (not for every button). Premium, editorial.
  static const Color primary = Color(0xFF2E6B4F);
  static const Color primaryLight = Color(0xFF3E8A66);
  static const Color primaryDark = Color(0xFF123A2A);

  /// Rich deep green for hero surfaces (balance card, prayer, logo tile).
  static const Color deepGreen = Color(0xFF0C3B2E);

  // ── Ink (primary actions & headings — the "b&w" anchor) ────
  /// Near-black warm ink. Headings, selected nav, icons.
  static const Color ink = Color(0xFF1C1D1A);
  static const Color inkSoft = Color(0xFF3B3C37);

  /// Slightly lifted ink for filled buttons — softer than pure black.
  static const Color inkButton = Color(0xFF2A2B24);

  // ── Soft accents (used sparingly, never all at once) ───────
  /// Muted sunrise gold — the one warm highlight.
  static const Color accentPink = Color(0xFFE3A338);
  static const Color gold = accentPink;
  static const Color secondary = accentPink;

  /// Sage green — soft cool accent for illustrations / chips.
  static const Color sage = Color(0xFF6D9773);

  /// Warm sand — quiet neutral accent.
  static const Color sand = Color(0xFFBB8A52);

  /// Warm taupe — quiet neutral accent.
  static const Color tertiary = Color(0xFF8A8575);

  // ── Dark Surface System (kept functional; refreshed later) ─
  static const Color darkBackground = Color(0xFF0E140F);
  static const Color darkSurface = Color(0xFF161C15);
  static const Color darkCard = Color(0xFF1D241B);

  // ── Light Surface System (the primary, professional theme) ─
  static const Color lightBackground = Color(0xFFF7F4EC); // warm cream paper
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardWarm = Color(0xFFFBF8F1);

  // ── Text System ────────────────────────────────────────────
  static const Color darkTextPrimary = Color(0xFFF4F2EA);
  static const Color darkTextSecondary = Color(0xFFADB3A4);
  static const Color darkTextHint = Color(0xFF7E8577);
  static const Color lightTextPrimary = Color(0xFF201E18); // warm ink
  static const Color lightTextSecondary = Color(0xFF6B665B);
  static const Color lightTextHint = Color(0xFF9A9488);

  /// Cream used for text/icons sitting on the deep pine hero.
  static const Color onHero = Color(0xFFF6F2E7);

  // ── Borders ────────────────────────────────────────────────
  static const Color darkBorder = Color(0xFF2A3326);
  static const Color lightBorder = Color(0xFFEAE4D6);

  // ── Semantic / Status ──────────────────────────────────────
  static const Color success = Color(0xFF2E8B57); // sea green (income)
  static const Color warning = Color(0xFFD99A3C); // amber
  static const Color error = Color(0xFFC0533C); // clay (expense / destructive)
  static const Color info = Color(0xFF5E82A8); // muted slate blue

  // ── Reusable Gradients ─────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryLight],
  );

  /// Warm sunrise gradient (pine → gold) for small brand accents.
  static const LinearGradient sunriseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, accentPink],
  );

  static const LinearGradient cardGradientDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1C241A), Color(0xFF141A12)],
  );

  static const LinearGradient cardGradientLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFFBF7EE)],
  );

  // ── Premium Balance Hero ───────────────────────────────────
  // Deep, rich pine. Reads as a dark premium card on cream paper; the
  // number sits on it in [onHero] cream.
  static const LinearGradient balanceRefinedGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF17543C), Color(0xFF0B3627)],
  );

  // ── 3D / Elevation ─────────────────────────────────────────
  /// Soft, warm, layered shadow for raised surfaces (cards, sheets, FAB).
  static const List<BoxShadow> softElevation = [
    BoxShadow(color: Color(0x0F2A1E08), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x14241B06), blurRadius: 18, offset: Offset(0, 10)),
  ];

  /// Deeper shadow for the hero / floating nav.
  static const List<BoxShadow> heroElevation = [
    BoxShadow(color: Color(0x222E6B4F), blurRadius: 28, offset: Offset(0, 16)),
  ];

  // ── Finance Chart Palette (warm, harmonious) ──────────────
  static const Color chartPrimaryPurple = Color(0xFF2E6B4F); // pine
  static const Color chartSoftBlue = Color(0xFF5E82A8); // slate
  static const Color chartWarmYellow = Color(0xFFD99A3C); // gold
  static const Color chartSoftGreen = Color(0xFF7BA37F); // sage

  // ── Compatibility aliases for legacy feature references ───
  static const Color incomeGreen = success;
  static const Color expenseViolet = primary;
  static const Color savingBlue = info;
  static const Color prayerDawnTop = Color(0xFF123A4F);
  static const Color prayerDawnBottom = Color(0xFF1C5A6B);
  static const Color prayerNightTop = Color(0xFF0E2233);
  static const Color prayerNightBottom = Color(0xFF123249);
  static const Color prayerAccent = Color(0xFFE2A64B);
  static const Color prayerGlow = Color(0xFFF3D27B);
  static const Color prayerMoon = Color(0xFFFFF2CC);
}
