import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder, CupertinoThemeData;
import 'presentation_platform.dart';

/// The web identity is also used by the mobile shell and application metadata.
abstract final class AppBrand {
  static const name = 'KEEKKOTT SAYYID ATTAKOYA THANGAL';
  static const service = 'Online Booking';
  static const title = '$name | $service';
}

abstract final class SanctuaryLayout {
  static const mobileBreakpoint = 768.0;
  static const pageMargin = 16.0;
  static const cardRadius = 16.0;
  static bool get phonePlatform =>
      presentationPlatform == TargetPlatform.iOS ||
      presentationPlatform == TargetPlatform.android;
  static bool mobile(BuildContext context) =>
      phonePlatform && MediaQuery.sizeOf(context).width < mobileBreakpoint;
}

/// Shared Stitch navigation surfaces for both the desktop and mobile shells.
abstract final class SanctuaryNavigationColors {
  static const container = Color(0xFFEEF6ED);
  static const border = Color(0xFFD5DCD4);
  static const gold = Color(0xFFCBA135);
  static const goldLight = Color(0xFFDFBF6B);
}

/// Scoped to phones. Desktop retains the existing theme and layout.
ThemeData mobileSanctuaryTheme(ThemeData base) => base.copyWith(
  scaffoldBackgroundColor: AppColors.canvas,
  textTheme: base.textTheme.copyWith(
    headlineLarge: base.textTheme.headlineLarge?.copyWith(fontSize: 28),
    headlineMedium: base.textTheme.headlineMedium?.copyWith(
      fontSize: 23,
      height: 1.35,
    ),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 14, height: 1.65),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 14, height: 1.65),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  ),
  inputDecorationTheme: base.inputDecorationTheme.copyWith(
    fillColor: AppColors.ivory,
    labelStyle: const TextStyle(fontSize: 14, color: AppColors.muted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
    helperMaxLines: 6,
    errorMaxLines: 6,
  ),
  cardTheme: base.cardTheme.copyWith(color: AppColors.cream),
  chipTheme: base.chipTheme.copyWith(
    backgroundColor: AppColors.ivory,
    selectedColor: AppColors.emerald,
    checkmarkColor: AppColors.brass,
    labelStyle: base.textTheme.labelLarge?.copyWith(
      color: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.ivory
            : AppColors.primary,
      ),
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
    side: const BorderSide(color: AppColors.outline),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
  ),
  listTileTheme: base.listTileTheme.copyWith(
    iconColor: AppColors.secondary,
    titleTextStyle: base.textTheme.titleMedium?.copyWith(
      color: AppColors.primary,
    ),
    subtitleTextStyle: base.textTheme.bodySmall?.copyWith(
      height: 1.65,
      color: AppColors.muted,
    ),
    minVerticalPadding: 12,
  ),
  dialogTheme: base.dialogTheme.copyWith(
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    titleTextStyle: base.textTheme.headlineMedium?.copyWith(fontSize: 23),
  ),
  dividerTheme: const DividerThemeData(color: AppColors.outline, thickness: 1),
);

abstract final class MaqamColors {
  static const ivory = Color(0xFFF8F5EE);
  static const forest = Color(0xFF143D2B);
  static const deep = Color(0xFF0B2218);
  static const gold = Color(0xFFC5A059);
  static const sage = Color(0xFFD8E2D9);
  static const warm = Color(0xFFF2ECE0);
  static const border = Color(0xFFE6DEC8);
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
