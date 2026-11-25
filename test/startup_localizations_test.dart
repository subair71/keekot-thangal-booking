import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/core/localization/maqam_localizations.dart';

void main() {
  for (final language in ['en', 'ml']) {
    test(
      'lightweight $language delegates match platform date pickers',
      () async {
        final locale = Locale(language);
        final localMaterial = await maqamLocalizationDelegates
            .whereType<LocalizationsDelegate<MaterialLocalizations>>()
            .single
            .load(locale);
        final localCupertino = await maqamLocalizationDelegates
            .whereType<LocalizationsDelegate<CupertinoLocalizations>>()
            .single
            .load(locale);
        final sample = DateTime(2026, 11, 24);
        final compact = localMaterial.formatCompactDate(sample);
        final full = localMaterial.formatFullDate(sample);
        final day = localCupertino.datePickerMediumDate(sample);
        final officialMaterial = await GlobalMaterialLocalizations.delegate
            .load(locale);
        final officialCupertino = await GlobalCupertinoLocalizations.delegate
            .load(locale);
        expect(compact, officialMaterial.formatCompactDate(sample));
        expect(full, officialMaterial.formatFullDate(sample));
        expect(day, officialCupertino.datePickerMediumDate(sample));
        expect(
          localMaterial.cancelButtonLabel,
          officialMaterial.cancelButtonLabel,
        );
        expect(
          localCupertino.datePickerMinute(5),
          officialCupertino.datePickerMinute(5),
        );
      },
    );
  }
}
