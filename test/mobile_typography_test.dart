import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';

void main() {
  test('reuse depends on the base theme, language and workspace colours', () {
    final base = buildTheme();
    final english = mobileSanctuaryTheme(base, language: 'en');
    expect(mobileSanctuaryTheme(base, language: 'en'), same(english));
    final ml = mobileSanctuaryTheme(base, language: 'ml');
    expect(ml.textTheme.titleMedium!.fontFamily, 'Noto Sans Malayalam');
    const accent = Color(0xff273c50);
    const tint = Color(0xffddddff);
    final staff = mobileSanctuaryTheme(
      base,
      language: 'ml',
      accent: accent,
      tint: tint,
    );
    expect(staff.colorScheme.primary, accent);
    expect(staff.colorScheme.primaryContainer, tint);
    final changed = base.copyWith(disabledColor: tint);
    expect(mobileSanctuaryTheme(changed, language: 'en').disabledColor, tint);
  });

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
      expect(title.fontFamily, 'Plus Jakarta Sans');
      expect(title.fontWeight, FontWeight.w700);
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
