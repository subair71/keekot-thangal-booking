import 'package:flutter/material.dart';

/// Single source for every colour, radius, spacing step and font family used
/// by the app. Feature code reads these names (or [SanctuaryTokens] from the
/// theme) instead of writing raw `Color(0x…)` values or font family strings.
/// `test/design_tokens_test.dart` keeps it that way.
abstract final class SanctuaryPalette {
  // Brand roles.
  static const primary = Color(0xFF003527);
  static const primaryAlt = Color(0xFF064E3B);
  static const secondary = Color(0xFF396754);
  static const accent = Color(0xFFC8A96A);
  static const accentLight = Color(0xFFDFBF6B);
  static const accentTint = Color(0xFFE4CF9B);
  static const goldText = Color(0xFF795B2C);
  static const onAccent = Color(0xFF1D1608);

  // Surfaces.
  static const page = Color(0xFFF8FAF6);
  // Premium redesign: warm ivory page and the hairline used around cards.
  static const ivory = Color(0xFFFBF8F1);
  static const hairline = Color(0xFFEFE7D6);
  static const fieldLine = Color(0xFFE2DACA);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceWarm = Color(0xFFFDFBF7);
  static const surfaceMuted = Color(0xFFF2F3EF);
  static const cream = Color(0xFFF3EFE6);
  static const sand = Color(0xFFEAE0C8);
  static const sandTint = Color(0xFFF3EAD6);
  static const selected = Color(0xFFE6F1EA);
  static const selectedStrong = Color(0xFFCCE6D9);
  static const infoTint = Color(0xFFEEF3E9);
  static const navigationTint = Color(0xFFEEF6ED);

  // Lines.
  static const outline = Color(0xFFCFD8D2);
  static const divider = Color(0xFFE3E8E2);
  static const handle = Color(0xFFBCC5BB);

  // Text.
  static const ink = Color(0xFF1E2A24);
  static const muted = Color(0xFF4C6359);
  static const onDark = Color(0xFFD9E6DF);

  // Status.
  static const danger = Color(0xFFB3261E);
  static const dangerTint = Color(0xFFFBEAE8);
  static const success = Color(0xFF2E7D4F);
  static const warning = Color(0xFFB87A2B);
  static const warningText = Color(0xFF80521A);
  static const warningTint = Color(0xFFFBF1D7);
  static const warningLine = Color(0xFFBB9142);
  static const warningInk = Color(0xFF654F21);
  static const infoLine = Color(0xFF92A985);
  static const infoInk = Color(0xFF294B38);

  // Role identities used by the mobile shell.
  static const khadim = Color(0xFF164F58);
  static const khadimTint = Color(0xFFDFEDEF);
  static const admin = Color(0xFF273C50);
  static const adminTint = Color(0xFFE2E8EE);
  static const nikah = Color(0xFF714754);
  static const nikahDeep = Color(0xFF65414D);
  static const nikahTint = Color(0xFFF1E4E5);
  static const nikahTintSoft = Color(0xFFF6ECEF);
  static const nikahLine = Color(0xFFE6CFD6);
  static const nikahLineSoft = Color(0xFFE6DCE0);
}

/// Decorative gradients, glows and illustration fills. Values are kept from
/// the original artwork; they are not general UI colours.
abstract final class SanctuaryDecor {
  static const heroBase = Color(0xFF153E30);
  // Premium redesign surfaces: deep emerald headers and the floating
  // capsule navigation, the plum Nikah panel, and soft lift shadows.
  static const premiumDeep = Color(0xFF002A1F);
  static const premiumNikah = Color(0xFF5A3743);
  static const premiumMist = Color(0xFFB9D3C7);
  static const premiumHeroTop = Color(0xE0002A1F);
  static const premiumHeroMid = Color(0x66002A1F);
  static const premiumHeroBottom = Color(0xF0002A1F);
  static const premiumHeaderShadow = Color(0x59002A1F);
  static const premiumCardShadow = Color(0x26002A1F);
  // Dims the page behind booking bottom sheets.
  static const sheetBarrier = Color(0x99001A13);
  static const heroScrimTop = Color(0x0D002219);
  static const heroScrimMid = Color(0x8C002219);
  static const heroScrimBottom = Color(0xE6002219);
  static const heroTextShadow = Color(0x66133222);
  static const heroPanelTop = Color(0xF2064E3B);
  static const heroPanelMid = Color(0xD9064E3B);
  static const heroPanelEnd = Color(0x33064E3B);
  static const foliageGlowClear = Color(0x00FFF1BD);
  static const foliageGlowStrong = Color(0x47FFF1BD);
  static const foliageGlowFaint = Color(0x09FFF1BD);
  static const foliageGlowSoft = Color(0x23FFF1BD);
  static const ivoryTransitionDeep = Color(0xFF0A5B3F);
  static const ivoryTransitionMid = Color(0xFF3F8D64);
  static const ivoryTransitionLight = Color(0xFFC6E0C3);
  static const homeChipLine = Color(0xFFB9D3C7);
  static const noticeHighlightRest = Color(0xFFFFF3A3);
  static const noticeHighlight = Color(0xFFFFD84D);
  static const noticeHighlightLine = Color(0xFFD5A600);
  static const dialogImageScrim = Color(0xE0113329);
  static const videoScrim = Color(0xD9102E23);
  static const videoShadeLight = Color(0x22000000);
  static const videoShadeDark = Color(0xCC000000);
  static const nikahGold1 = Color(0xFFD4A348);
  static const nikahGold2 = Color(0xFFEAC26D);
  static const nikahGold3 = Color(0xFFFBDC98);
  static const nikahGold4 = Color(0xFFE5B75C);
  static const nikahGold5 = Color(0xFFCC9740);
  static const nikahGoldShadow = Color(0x29845B22);
  static const nikahGoldInk = Color(0xFF382711);
  static const nikahGoldStroke = Color(0x809E712F);
  static const nikahShineClear = Color(0x00FFFADC);
  static const nikahShineStrong = Color(0xB3FFFADC);
  static const nikahShineFaint = Color(0x23FFFADC);
  static const nikahShineSoft = Color(0x41FFFADC);
  static const nikahCardBand = Color(0xFFF4DFAB);
  static const nikahCardInk = Color(0xFF533D14);
  static const nikahCardPaper = Color(0xFFF7F2E4);
}

/// sm: tags and tiles. md: buttons, fields and rows. lg: cards.
/// xl: sheets, dialogs and the home header.
abstract final class SanctuaryRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
}

abstract final class SanctuarySpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
}

/// One typeface across the app: Plus Jakarta Sans for every heading, label
/// and body line, with Noto Sans Malayalam for Malayalam text. `display` and
/// `serif` remain as aliases so headings keep their weight and size roles.
abstract final class AppFonts {
  static const body = 'Plus Jakarta Sans';
  static const display = body;
  static const serif = body;
  static const malayalam = 'Noto Sans Malayalam';
}

/// Theme-level token set. Widgets that are not `const` can read
/// `context.tokens` so a future dark variant only has to change this object.
@immutable
class SanctuaryTokens extends ThemeExtension<SanctuaryTokens> {
  const SanctuaryTokens({
    required this.primary,
    required this.accent,
    required this.page,
    required this.surface,
    required this.surfaceWarm,
    required this.selected,
    required this.outline,
    required this.ink,
    required this.muted,
    required this.danger,
    required this.success,
  });

  static const light = SanctuaryTokens(
    primary: SanctuaryPalette.primary,
    accent: SanctuaryPalette.accent,
    page: SanctuaryPalette.page,
    surface: SanctuaryPalette.surface,
    surfaceWarm: SanctuaryPalette.surfaceWarm,
    selected: SanctuaryPalette.selected,
    outline: SanctuaryPalette.outline,
    ink: SanctuaryPalette.ink,
    muted: SanctuaryPalette.muted,
    danger: SanctuaryPalette.danger,
    success: SanctuaryPalette.success,
  );

  final Color primary, accent, page, surface, surfaceWarm, selected;
  final Color outline, ink, muted, danger, success;

  @override
  SanctuaryTokens copyWith({
    Color? primary,
    Color? accent,
    Color? page,
    Color? surface,
    Color? surfaceWarm,
    Color? selected,
    Color? outline,
    Color? ink,
    Color? muted,
    Color? danger,
    Color? success,
  }) => SanctuaryTokens(
    primary: primary ?? this.primary,
    accent: accent ?? this.accent,
    page: page ?? this.page,
    surface: surface ?? this.surface,
    surfaceWarm: surfaceWarm ?? this.surfaceWarm,
    selected: selected ?? this.selected,
    outline: outline ?? this.outline,
    ink: ink ?? this.ink,
    muted: muted ?? this.muted,
    danger: danger ?? this.danger,
    success: success ?? this.success,
  );

  @override
  SanctuaryTokens lerp(SanctuaryTokens? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return SanctuaryTokens(
      primary: l(primary, other.primary),
      accent: l(accent, other.accent),
      page: l(page, other.page),
      surface: l(surface, other.surface),
      surfaceWarm: l(surfaceWarm, other.surfaceWarm),
      selected: l(selected, other.selected),
      outline: l(outline, other.outline),
      ink: l(ink, other.ink),
      muted: l(muted, other.muted),
      danger: l(danger, other.danger),
      success: l(success, other.success),
    );
  }
}

extension SanctuaryTokensContext on BuildContext {
  SanctuaryTokens get tokens =>
      Theme.of(this).extension<SanctuaryTokens>() ?? SanctuaryTokens.light;
}
