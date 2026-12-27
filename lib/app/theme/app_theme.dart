import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart'
    show CupertinoPageTransitionsBuilder, CupertinoThemeData;
import 'presentation_platform.dart';
import 'mobile_typography.dart';
import 'sanctuary_tokens.dart';

export '../app_brand.dart';
export 'sanctuary_tokens.dart';

/// Enlarge both theme text and explicit widget sizes before applying the
/// platform's accessibility curve. Dialogs inherit this from the navigator.
class AppTextScaler extends TextScaler {
  const AppTextScaler(this.platform);
  final TextScaler platform;

  static Widget wrap(BuildContext context, Widget child) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(textScaler: AppTextScaler(media.textScaler)),
      child: child,
    );
  }

  @override
  double scale(double fontSize) => platform.scale(fontSize * 1.125);

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is AppTextScaler && other.platform == platform;

  @override
  int get hashCode => platform.hashCode;
}

abstract final class SanctuaryLayout {
  static const mobileBreakpoint = 768.0;
  static const pageMargin = 20.0;
  static const cardRadius = SanctuaryRadius.lg;
  static bool get phonePlatform =>
      presentationPlatform == TargetPlatform.iOS ||
      presentationPlatform == TargetPlatform.android;
  static TextStyle? inputStyle(BuildContext context) => mobile(context)
      ? Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w400)
      : null;
  static bool mobile(BuildContext context) =>
      phonePlatform && MediaQuery.sizeOf(context).width < mobileBreakpoint;
}

/// Shared Stitch navigation surfaces for both the desktop and mobile shells.
abstract final class SanctuaryNavigationColors {
  static const container = SanctuaryPalette.navigationTint;
  static const border = SanctuaryPalette.outline;
  static const gold = SanctuaryPalette.accent;
  static const goldLight = SanctuaryPalette.accentLight;
}

// Keep only the last variant per live base theme. An inherited theme replacement
// gets its own entry and the old base can be garbage collected.
final _phoneThemeCache =
    Expando<({(String, Color, Color) variant, ThemeData theme})>();

/// Scoped to phones. Desktop retains the existing theme and layout.
ThemeData mobileSanctuaryTheme(
  ThemeData base, {
  required String language,
  Color accent = SanctuaryPalette.primaryAlt,
  Color tint = SanctuaryPalette.selected,
}) {
  final variant = (language, accent, tint);
  final cached = _phoneThemeCache[base];
  if (cached != null && cached.variant == variant) return cached.theme;

  // Ivory page and hairline borders. Controls use the md radius, cards lg
  // and sheets xl; only the floating bottom bar is a full pill.
  const line = SanctuaryPalette.hairline, paper = SanctuaryPalette.ivory;
  const control = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SanctuaryRadius.md)),
  );
  final type = mobileTypography(
    base.textTheme,
    accent: accent,
    malayalam: language == 'ml',
  );
  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(SanctuaryRadius.md),
        borderSide: BorderSide(color: color, width: width),
      );
  final theme = base.copyWith(
    scaffoldBackgroundColor: paper,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    colorScheme: base.colorScheme.copyWith(
      primary: accent,
      secondary: accent,
      primaryContainer: tint,
      secondaryContainer: tint,
      surface: paper,
      outline: line,
    ),
    textTheme: type,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: type.labelLarge,
        backgroundColor: accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: control,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        textStyle: type.labelLarge,
        backgroundColor: Colors.white,
        foregroundColor: accent,
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: control,
        side: const BorderSide(color: SanctuaryPalette.fieldLine),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: type.labelLarge,
        foregroundColor: accent,
        minimumSize: const Size(48, 48),
        shape: control,
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: Colors.white,
      hintStyle: type.titleMedium?.copyWith(
        color: AppColors.muted,
        fontWeight: FontWeight.w400,
      ),
      labelStyle: type.labelMedium?.copyWith(color: AppColors.ink),
      floatingLabelStyle: type.labelMedium?.copyWith(color: accent),
      helperStyle: type.bodySmall?.copyWith(color: AppColors.muted),
      errorStyle: type.bodySmall?.copyWith(color: base.colorScheme.error),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      helperMaxLines: 6,
      errorMaxLines: 6,
      border: field(SanctuaryPalette.fieldLine),
      enabledBorder: field(SanctuaryPalette.fieldLine),
      focusedBorder: field(accent, 2),
    ),
    chipTheme: base.chipTheme.copyWith(
      labelStyle: type.labelMedium,
      backgroundColor: Colors.white,
      selectedColor: tint,
      checkmarkColor: accent,
      side: const BorderSide(color: line),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(SanctuaryRadius.sm)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: paper,
      insetPadding: const EdgeInsets.all(18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SanctuaryRadius.xl),
      ),
    ),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(
      backgroundColor: paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SanctuaryRadius.xl),
        ),
      ),
    ),
    cardTheme: base.cardTheme.copyWith(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
        side: const BorderSide(color: line),
      ),
    ),
    dividerColor: line,
    // List rows share the title role of cards instead of large body text.
    listTileTheme: base.listTileTheme.copyWith(
      titleTextStyle: type.titleMedium?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w600,
      ),
      subtitleTextStyle: type.bodySmall?.copyWith(color: AppColors.muted),
    ),
    segmentedButtonTheme: const SegmentedButtonThemeData(
      style: ButtonStyle(shape: WidgetStatePropertyAll(control)),
    ),
    extensions: const [SanctuaryTokens.light],
  );
  _phoneThemeCache[base] = (variant: variant, theme: theme);
  return theme;
}

abstract final class HomeColors {
  static const page = SanctuaryPalette.page;
  static const ivory = SanctuaryPalette.surfaceWarm;
  static const emerald = SanctuaryPalette.primaryAlt;
  static const primary = SanctuaryPalette.primary;
  static const sand = SanctuaryPalette.sand;
  static const gold = SanctuaryPalette.accent;
  static const selected = SanctuaryPalette.selectedStrong;
  static const outline = SanctuaryPalette.outline;
  static const muted = SanctuaryPalette.muted;

  static BoxDecoration card({bool accented = false}) => BoxDecoration(
    color: accented ? ivory : Colors.white,
    borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
    border: Border.all(color: accented ? gold.withValues(alpha: .4) : outline),
    boxShadow: [
      BoxShadow(
        color: primary.withValues(alpha: .035),
        blurRadius: 4,
        offset: const Offset(0, 2),
      ),
    ],
  );
}

/// Legacy names kept for existing call sites; every value now comes from
/// [SanctuaryPalette] so all screens share one palette.
abstract final class AppColors {
  static const canvas = SanctuaryPalette.page,
      primary = SanctuaryPalette.primary;
  static const emerald = SanctuaryPalette.primary,
      secondary = SanctuaryPalette.secondary,
      ivory = SanctuaryPalette.surfaceWarm;
  static const white = SanctuaryPalette.surface,
      cream = SanctuaryPalette.cream,
      outline = SanctuaryPalette.outline;
  static const gold = SanctuaryPalette.accent,
      mint = SanctuaryPalette.selected,
      mintStrong = SanctuaryPalette.sand;
  static const ink = SanctuaryPalette.ink,
      muted = SanctuaryPalette.muted,
      rose = SanctuaryPalette.dangerTint,
      error = SanctuaryPalette.danger;
  static const forest = SanctuaryPalette.primary,
      brass = SanctuaryPalette.accent,
      available = SanctuaryPalette.success,
      limited = SanctuaryPalette.warning,
      limitedText = SanctuaryPalette.warningText,
      goldText = SanctuaryPalette.goldText;
  static const disabled = SanctuaryPalette.surfaceMuted;
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    platform: presentationPlatform,
    cupertinoOverrideTheme: const CupertinoThemeData(
      primaryColor: AppColors.emerald,
      scaffoldBackgroundColor: AppColors.ivory,
      barBackgroundColor: AppColors.ivory,
    ),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        ...const PageTransitionsTheme().builders,
        TargetPlatform.iOS: const CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: const PredictiveBackPageTransitionsBuilder(),
      },
    ),
    splashFactory: presentationPlatform == TargetPlatform.iOS
        ? NoSplash.splashFactory
        : null,
    fontFamily: AppFonts.body,
    fontFamilyFallback: const [AppFonts.malayalam],
    scaffoldBackgroundColor: AppColors.ivory,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.emerald,
      primary: AppColors.emerald,
      secondary: AppColors.secondary,
      surface: AppColors.ivory,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      onPrimary: AppColors.ivory,
      primaryContainer: AppColors.cream,
      onPrimaryContainer: AppColors.emerald,
      secondaryContainer: AppColors.cream,
      onSecondaryContainer: AppColors.emerald,
      outline: AppColors.secondary,
      outlineVariant: AppColors.outline,
      error: AppColors.error,
    ),
  );
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(8)),
  );
  return base.copyWith(
    textTheme: base.textTheme
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.emerald)
        .copyWith(
          displayLarge: const TextStyle(
            fontFamily: AppFonts.display,
            fontSize: 48,
            height: 1.22,
            fontWeight: FontWeight.w700,
            color: AppColors.emerald,
          ),
          headlineLarge: const TextStyle(
            fontFamily: AppFonts.display,
            fontSize: 32,
            height: 1.28,
            fontWeight: FontWeight.w700,
            color: AppColors.emerald,
          ),
          headlineMedium: const TextStyle(
            fontFamily: AppFonts.display,
            fontSize: 24,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: AppColors.emerald,
          ),
          titleLarge: const TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 17,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
          bodyLarge: const TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 16,
            height: 1.6,
            color: AppColors.ink,
          ),
          bodyMedium: const TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 16,
            height: 1.6,
            color: AppColors.muted,
          ),
          labelLarge: const TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: shape,
        backgroundColor: AppColors.emerald,
        foregroundColor: AppColors.white,
        textStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: shape,
        side: const BorderSide(color: AppColors.outline),
        foregroundColor: AppColors.emerald,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: shape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.all(16),
      floatingLabelStyle: const TextStyle(
        color: AppColors.emerald,
        fontWeight: FontWeight.w600,
      ),
      helperMaxLines: 3,
      errorMaxLines: 3,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.secondary, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.mintStrong,
      indicatorShape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? AppColors.emerald
              : AppColors.muted,
        ),
      ),
      iconTheme: const WidgetStatePropertyAll(
        IconThemeData(color: AppColors.emerald, size: 21),
      ),
    ),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 400),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.emerald,
      contentTextStyle: const TextStyle(color: AppColors.white, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.emerald,
      linearTrackColor: AppColors.mint,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.white,
      selectedColor: AppColors.mintStrong,
      side: const BorderSide(color: AppColors.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.ivory,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    cardTheme: CardThemeData(
      color: AppColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.outline),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.ivory,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.ivory,
      foregroundColor: AppColors.emerald,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    drawerTheme: const DrawerThemeData(backgroundColor: AppColors.ivory),
    dataTableTheme: DataTableThemeData(
      headingRowColor: const WidgetStatePropertyAll(AppColors.cream),
      headingTextStyle: const TextStyle(
        fontWeight: FontWeight.w700,
        color: AppColors.emerald,
      ),
      dataTextStyle: const TextStyle(color: AppColors.ink, fontSize: 14),
      dividerThickness: 1,
      dataRowMinHeight: 56,
      dataRowMaxHeight: 96,
    ),
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: AppColors.ivory,
      headerBackgroundColor: AppColors.emerald,
      headerForegroundColor: AppColors.ivory,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppColors.ivory,
      elevation: 2,
    ),
    dropdownMenuTheme: const DropdownMenuThemeData(
      textStyle: TextStyle(fontSize: 16, color: AppColors.ink),
    ),
    focusColor: AppColors.brass.withValues(alpha: .28),
    dividerColor: AppColors.outline,
    extensions: const [SanctuaryTokens.light],
  );
}
