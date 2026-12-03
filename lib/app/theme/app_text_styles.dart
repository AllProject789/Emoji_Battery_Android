import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'app_colors.dart';

/// Text styles. Rounded "Baloo 2" font like the target app.
/// Bundled locally: assets/fonts/Baloo2.ttf.
///
/// Usage: `Text('Hi', style: AppTextStyles.heading())`
/// Font sizes are design sizes (360x800) — `.sp` is applied inside.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle _base({required double fontSize, required FontWeight weight, Color? color, double height = 1.25}) {
    return TextStyle(
      fontFamily: 'Baloo2',
      fontSize: fontSize.sp,
      fontWeight: weight,
      color: color ?? AppColors.textPrimary,
      height: height,
    );
  }

  /// Page / hero titles ("Get All Features", onboarding titles).
  static TextStyle heading({Color? color, double fontSize = 26}) =>
      _base(fontSize: fontSize, weight: FontWeight.w800, color: color, height: 1.15);

  /// Screen titles, section titles ("🔥 Trending", "Status Bar Custom").
  static TextStyle title({Color? color, double fontSize = 20}) =>
      _base(fontSize: fontSize, weight: FontWeight.w800, color: color);

  /// Card titles, labels ("Height", "Language Setting").
  static TextStyle subtitle({Color? color, double fontSize = 16}) =>
      _base(fontSize: fontSize, weight: FontWeight.w700, color: color);

  /// Body copy (muted by default).
  static TextStyle body({Color? color, double fontSize = 14}) =>
      _base(fontSize: fontSize, weight: FontWeight.w500, color: color ?? AppColors.textSecondary, height: 1.35);

  /// Buttons / chips.
  static TextStyle button({Color? color, double fontSize = 18}) =>
      _base(fontSize: fontSize, weight: FontWeight.w800, color: color ?? AppColors.white);

  /// Tiny captions ("Ad", "36dp").
  static TextStyle caption({Color? color, double fontSize = 12}) =>
      _base(fontSize: fontSize, weight: FontWeight.w700, color: color);
}
