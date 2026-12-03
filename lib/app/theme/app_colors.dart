import 'package:flutter/material.dart';

/// Single source of truth for every color in the app (pink theme).
/// Values picked from the target app — docs/reference/target_app/.
class AppColors {
  AppColors._();

  // Backgrounds
  static const Color bgTop = Color(0xFFFDF0F8); // pastel pink
  static const Color bgBottom = Color(0xFFF3E8FF); // pastel lavender
  static const Color background = bgTop;
  static const Color surface = Color(0xFFFFFFFF);
  static const Color adLoadingBase = Color(0xFFEFEFEF);
  static const Color adLoadingHighlight = Color(0xFFF8F8F8);
  static const Color adLoadingBorder = Color(0xFFF0EEF2);

  /// Lilac card fill (Enable card, accordion headers, round icon buttons).
  static const Color surfaceTint = Color(0xFFF7EEFF);

  /// Home header round buttons (Search / Crown / Favourites) — brighter lavender than surfaceTint.
  static const Color headerButton = Color(0xFFE5CCFF);

  // Brand
  static const Color primary = Color(0xFFB13BFF); // purple
  static const Color secondary = Color(0xFFFF3D9A); // pink
  static const Color pinkSoft = Color(0xFFFFB3D9);
  static const Color lilac = Color(0xFFE9D5FF); // card borders
  static const Color lilacStrong = Color(0xFFC79BFF); // selected borders / pills
  static const Color gold = Color(0xFFFFC233); // crown / premium

  // Text
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B6680);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // Status
  static const Color success = Color(0xFF34C77B);
  static const Color error = Color(0xFFFF5A5F);

  /// Pastel rainbow battery segments (Customize tab hero art).
  static const List<Color> rainbow = [
    Color(0xFFFF9EC7),
    Color(0xFFFFC98A),
    Color(0xFFFFE27A),
    Color(0xFF9EE6A8),
    Color(0xFF8FD3FF),
    Color(0xFFC6A8FF),
  ];
}

class AppGradients {
  AppGradients._();

  /// Main CTA gradient (Apply, Start, Agree, Get it Free...).
  static const brand = LinearGradient(
    colors: [AppColors.primary, AppColors.secondary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Disabled CTA.
  static const brandDisabled = LinearGradient(colors: [Color(0xFFE2C6FF), Color(0xFFFFC2DE)]);

  /// Page background.
  static const page = LinearGradient(
    colors: [AppColors.bgTop, AppColors.bgBottom],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Big pink feature cards (Customize tab, Get Premium banner base).
  static const pinkCard = LinearGradient(
    colors: [Color(0xFFFFD6EC), Color(0xFFF9C4FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Default sky behind the status bar preview.
  static const sky = LinearGradient(
    colors: [Color(0xFF8FD3FF), Color(0xFFCDEBFF)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

/// Corner radii (wrap with `.r` at use site).
class AppRadii {
  AppRadii._();
  static const double sm = 12;
  static const double md = 18;
  static const double lg = 24;
  static const double pill = 100;
}

class AppShadows {
  AppShadows._();
  static final soft = [
    BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 18, offset: const Offset(0, 6)),
  ];
  static final glow = [
    BoxShadow(color: AppColors.secondary.withValues(alpha: 0.35), blurRadius: 20, offset: const Offset(0, 8)),
  ];
}

/// Durations for consistent motion.
class AppMotion {
  AppMotion._();
  static const fast = Duration(milliseconds: 180);
  static const medium = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 600);
  static const stagger = Duration(milliseconds: 60);
}
