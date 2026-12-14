import 'package:flutter/material.dart';
import 'sanctuary_tokens.dart';

/// Type scale used inside the reference phone frames, before device text scaling.
TextTheme mobileTypography(
  TextTheme base, {
  required Color accent,
  required bool malayalam,
}) {
  const sans = AppFonts.body,
      serif = AppFonts.serif,
      ml = AppFonts.malayalam;
  final controls = base.apply(
    fontFamily: malayalam ? ml : sans,
    fontFamilyFallback: malayalam ? const [sans] : const [ml],
  );
  TextStyle display(double size) => TextStyle(
    fontFamily: malayalam ? ml : serif,
    fontFamilyFallback: malayalam ? const [sans] : const [ml],
    fontVariations: malayalam ? null : [FontVariation('opsz', size)],
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: accent,
    height: malayalam ? 1.4 : 1.08,
    letterSpacing: malayalam ? 0 : -size * .03,
  );
  TextStyle? ui(
    TextStyle? style,
    double size,
    double height,
    FontWeight weight,
  ) => style?.copyWith(
    fontSize: size,
    height: malayalam && height < 1.45 ? 1.45 : height,
    fontWeight: weight,
    letterSpacing: 0,
  );
  return controls.copyWith(
    displayLarge: display(38),
    displayMedium: display(34),
    displaySmall: display(32),
    headlineLarge: display(32),
    headlineMedium: display(24),
    headlineSmall: display(22),
    titleLarge: ui(controls.titleLarge, 15, 1.35, FontWeight.w700),
    titleMedium: ui(controls.titleMedium, 13, 1.4, FontWeight.w500),
    titleSmall: ui(controls.titleSmall, 13, 1.35, FontWeight.w700),
    bodyLarge: ui(controls.bodyLarge, 16, 1.5, FontWeight.w400),
    bodyMedium: ui(controls.bodyMedium, 14, 1.48, FontWeight.w400),
    bodySmall: ui(controls.bodySmall, 12, 1.45, FontWeight.w400),
    labelLarge: ui(controls.labelLarge, 13, 1.35, FontWeight.w700),
    labelMedium: ui(controls.labelMedium, 12, 1.35, FontWeight.w600),
    labelSmall: ui(controls.labelSmall, 9, 1.35, FontWeight.w700),
  );
}
