import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart'
    show CupertinoPageTransitionsBuilder, CupertinoThemeData;
import 'presentation_platform.dart';
import 'mobile_typography.dart';

export '../app_brand.dart';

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
  static const cardRadius = 16.0;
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

/// Mobile palette sampled from the approved premium PDF screen panels.
/// Preserve the role-specific accent and the existing bundled typefaces.
abstract final class SanctuaryPremiumColors {
  static const paper = Color(0xFFFAF9F4);
  static const surface = Color(0xFFFDFCFA);
  static const line = Color(0xFFDCE2D9);
  static const visitorInk = Color(0xFF1B5848);
  static const visitorTint = Color(0xFFDEEBE1);
  static const goldWash = Color(0xFFFFF6DE);
  static const notice = Color(0xFFEEF1E7);
}

/// Shared Stitch navigation surfaces for both the desktop and mobile shells.
abstract final class SanctuaryNavigationColors {
  static const container = Color(0xFFEEF6ED);
  static const border = Color(0xFFD5DCD4);
  static const gold = Color(0xFFCBA135);
  static const goldLight = Color(0xFFDFBF6B);
}

// Keep only the last variant per live base theme. An inherited theme replacement
// gets its own entry and the old base can be garbage collected.
final _phoneThemeCache =
    Expando<({(String, Color, Color) variant, ThemeData theme})>();

/// Scoped to phones. Desktop retains the existing theme and layout.
ThemeData mobileSanctuaryTheme(
  ThemeData base, {
  required String language,
  Color accent = SanctuaryPremiumColors.visitorInk,
  Color tint = SanctuaryPremiumColors.visitorTint,
}) {
  final variant = (language, accent, tint);
  final cached = _phoneThemeCache[base];
  if (cached != null && cached.variant == variant) return cached.theme;

  const line = SanctuaryPremiumColors.line,
      paper = SanctuaryPremiumColors.paper,
      surface = SanctuaryPremiumColors.surface;
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  final type = mobileTypography(
    base.textTheme,
    accent: accent,
    malayalam: language == 'ml',
  );
  final theme = base.copyWith(
    scaffoldBackgroundColor: paper,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    colorScheme: base.colorScheme.copyWith(
      primary: accent,
      secondary: accent,
      primaryContainer: tint,
      secondaryContainer: tint,
      surface: surface,
      onPrimary: AppColors.white,
      outline: line,
      outlineVariant: line,
    ),
    textTheme: type,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: type.labelLarge,
        backgroundColor: accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        textStyle: type.labelLarge,
        backgroundColor: surface,
        foregroundColor: accent,
        minimumSize: const Size(48, 48),
        shape: shape,
        side: const BorderSide(color: line),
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
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      fillColor: surface,
      hintStyle: type.titleMedium?.copyWith(
        color: AppColors.muted,
        fontWeight: FontWeight.w400,
      ),
      labelStyle: type.labelMedium?.copyWith(color: AppColors.ink),
      floatingLabelStyle: type.labelMedium?.copyWith(color: accent),
      helperStyle: type.bodySmall?.copyWith(color: AppColors.muted),
      errorStyle: type.bodySmall?.copyWith(color: base.colorScheme.error),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      helperMaxLines: 6,
      errorMaxLines: 6,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
        borderSide: BorderSide(color: line),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
        borderSide: BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: accent, width: 2),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      labelStyle: type.labelMedium,
      backgroundColor: surface,
      selectedColor: tint,
      checkmarkColor: accent,
      side: const BorderSide(color: line),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    ),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: surface,
      insetPadding: const EdgeInsets.all(18),
    ),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
    cardTheme: base.cardTheme.copyWith(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SanctuaryLayout.cardRadius),
        side: const BorderSide(color: line),
      ),
    ),
    appBarTheme: base.appBarTheme.copyWith(backgroundColor: paper),
    drawerTheme: base.drawerTheme.copyWith(backgroundColor: paper),
    navigationBarTheme: base.navigationBarTheme.copyWith(
      backgroundColor: surface,
      indicatorColor: tint,
    ),
    dividerColor: line,
  );
  _phoneThemeCache[base] = (variant: variant, theme: theme);
  return theme;
}

abstract final class HomeColors {
  static const page = Color(0xFFF8FAF6);
  static const ivory = Color(0xFFFDFBF7);
  static const emerald = Color(0xFF064E3B);
  static const primary = Color(0xFF003527);
  static const sand = Color(0xFFEAE0C8);
  static const gold = Color(0xFFC8A96A);
  static const selected = Color(0xFFCCE6D9);
  static const outline = Color(0xFFCFD8D2);
  static const muted = Color(0xFF4C6359);

  static BoxDecoration card({bool accented = false}) => BoxDecoration(
    color: accented ? ivory : Colors.white,
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: accented ? gold.withValues(alpha: .4) : outline),
    boxShadow: const [
      BoxShadow(color: Color(0x09003527), blurRadius: 4, offset: Offset(0, 2)),
    ],
  );
}

abstract final class AppColors {
  static const canvas = Color(0xFFF4FBF3), primary = Color(0xFF002219);
  static const emerald = Color(0xFF13382D),
      secondary = Color(0xFF396754),
      ivory = Color(0xFFFBF9F5);
  static const white = Color(0xFFFFFFFF),
      cream = Color(0xFFF3EFE6),
      outline = Color(0xFFDCD6C7);
  static const gold = Color(0xFFB89354),
      mint = Color(0xFFEDF4EF),
      mintStrong = Color(0xFFE9DCC0);
  static const ink = Color(0xFF202722),
      muted = Color(0xFF5C675E),
      rose = Color(0xFFFFF1F2),
      error = Color(0xFFA3382D);
  static const forest = Color(0xFF0E2921),
      brass = Color(0xFFC8A462),
      available = Color(0xFF226B4A),
      limited = Color(0xFFB87A2B),
      limitedText = Color(0xFF80521A),
      goldText = Color(0xFF795B2C);
  static const disabled = Color(0xFFEAE5DA);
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
    fontFamily: 'Plus Jakarta Sans',
    fontFamilyFallback: const ['Noto Sans Malayalam'],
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
            fontFamily: 'Playfair Display',
            fontSize: 48,
            height: 1.22,
            fontWeight: FontWeight.w500,
            color: AppColors.emerald,
          ),
          headlineLarge: const TextStyle(
            fontFamily: 'Playfair Display',
            fontSize: 32,
            height: 1.28,
            fontWeight: FontWeight.w500,
            color: AppColors.emerald,
          ),
          headlineMedium: const TextStyle(
            fontFamily: 'Playfair Display',
            fontSize: 24,
            height: 1.2,
            fontWeight: FontWeight.w500,
            color: AppColors.emerald,
          ),
          titleLarge: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 17,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
          bodyLarge: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 16,
            height: 1.6,
            color: AppColors.ink,
          ),
          bodyMedium: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 16,
            height: 1.6,
            color: AppColors.muted,
          ),
          labelLarge: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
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
          fontFamily: 'Plus Jakarta Sans',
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
          fontFamily: 'Plus Jakarta Sans',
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
  );
}
