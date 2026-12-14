import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';

/// Keeps colours, fonts and radii coming from `sanctuary_tokens.dart` so
/// screens cannot drift apart again.
void main() {
  final sources = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .where((file) => !file.path.contains('${Platform.pathSeparator}theme'))
      .toList();

  test('feature code uses palette names instead of raw colours', () {
    final raw = RegExp(r'(?<![\w.])Color\(0x');
    final offenders = [
      for (final file in sources)
        // The PDF renderer draws with dart:ui colours for printing only.
        if (!file.path.contains('${Platform.pathSeparator}pdf') &&
            raw.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(offenders, isEmpty, reason: 'Use SanctuaryPalette/SanctuaryDecor');
  });

  test('feature code uses AppFonts instead of font family strings', () {
    final raw = RegExp(
      r"'(Playfair Display|Plus Jakarta Sans|Noto Sans Malayalam|Newsreader)'",
    );
    final offenders = [
      for (final file in sources)
        if (raw.hasMatch(file.readAsStringSync())) file.path,
    ];
    expect(offenders, isEmpty, reason: 'Use AppFonts');
  });

  test('legacy colour names resolve to the shared palette', () {
    expect(AppColors.emerald, SanctuaryPalette.primary);
    expect(HomeColors.primary, SanctuaryPalette.primary);
    expect(AppColors.gold, SanctuaryPalette.accent);
    expect(HomeColors.gold, SanctuaryPalette.accent);
    expect(SanctuaryNavigationColors.gold, SanctuaryPalette.accent);
    expect(SanctuaryLayout.cardRadius, SanctuaryRadius.lg);
    final card = HomeColors.card().borderRadius! as BorderRadius;
    expect(card.topLeft.x, SanctuaryRadius.lg);
  });

  test('both themes expose the token extension', () {
    final theme = buildTheme();
    expect(theme.extension<SanctuaryTokens>(), SanctuaryTokens.light);
    final phone = mobileSanctuaryTheme(theme, language: 'en');
    expect(phone.extension<SanctuaryTokens>(), SanctuaryTokens.light);
  });
}
