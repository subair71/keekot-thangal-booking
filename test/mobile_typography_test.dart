import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';

void main() {
  test(
    'phone theme matches reference type sizes, families and role colours',
    () {
      const ink = Color(0xff273c50);
      final theme = mobileSanctuaryTheme(
        buildTheme(),
        language: 'en',
        accent: ink,
      );
      final title = theme.textTheme.headlineLarge!;
      expect(title.fontFamily, 'Newsreader');
      expect(title.fontWeight, FontWeight.w600);
      expect(title.fontSize, 32);
      expect(title.color, ink);
      final button = theme.filledButtonTheme.style!.textStyle!.resolve({});
      expect(button?.fontFamily, 'Plus Jakarta Sans');
      expect(button?.fontSize, 13);
      expect(theme.inputDecorationTheme.hintStyle?.fontSize, 13);
    },
  );

  test(
    'Malayalam headings, fields and controls use Noto at accessible line heights',
    () {
      final theme = mobileSanctuaryTheme(buildTheme(), language: 'ml');
      for (final style in [
        theme.textTheme.headlineLarge,
        theme.textTheme.bodyMedium,
        theme.inputDecorationTheme.hintStyle,
        theme.filledButtonTheme.style!.textStyle!.resolve({}),
      ]) {
        expect(style?.fontFamily, 'Noto Sans Malayalam');
        expect(style!.height, greaterThanOrEqualTo(1.4));
        expect(style.letterSpacing, 0);
      }
    },
  );
}
