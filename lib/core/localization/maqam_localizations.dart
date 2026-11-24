import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_custom.dart';
import 'package:intl/intl.dart';

import 'maqam_date_data.dart';

/// Refer only to translations offered by the language switch. Flutter's
/// global delegates otherwise retain the generated catalogs for every locale.
const maqamLocalizationDelegates = <LocalizationsDelegate<dynamic>>[
  _LocaleDelegate<MaterialLocalizations>(_material),
  _LocaleDelegate<CupertinoLocalizations>(_cupertino),
  _LocaleDelegate<WidgetsLocalizations>(_widgets),
];

class _LocaleDelegate<T> extends LocalizationsDelegate<T> {
  const _LocaleDelegate(this.create);
  final T Function(String) create;

  @override
  bool isSupported(Locale locale) =>
      dateSymbols.containsKey(locale.languageCode);

  @override
  Future<T> load(Locale locale) {
    _registerDateFormats();
    return SynchronousFuture(create(locale.languageCode));
  }

  @override
  bool shouldReload(_LocaleDelegate<T> old) => false;
}

bool _registered = false;
void _registerDateFormats() {
  if (_registered) return;
  for (final entry in dateSymbols.entries) {
    initializeDateFormattingCustom(
      locale: entry.key,
      symbols: entry.value,
      patterns: datePatterns[entry.key],
    );
  }
  _registered = true;
}

MaterialLocalizations _material(String lang) {
  final create = lang == 'ml'
      ? MaterialLocalizationMl.new
      : MaterialLocalizationEn.new;
  return create(
    fullYearFormat: DateFormat.y(lang),
    compactDateFormat: DateFormat.yMd(lang),
    shortDateFormat: DateFormat.yMMMd(lang),
    mediumDateFormat: DateFormat.MMMEd(lang),
    longDateFormat: DateFormat.yMMMMEEEEd(lang),
    yearMonthFormat: DateFormat.yMMMM(lang),
    shortMonthDayFormat: DateFormat.MMMd(lang),
    decimalFormat: NumberFormat.decimalPattern(lang),
    twoDigitZeroPaddedFormat: NumberFormat('00', lang),
  );
}

CupertinoLocalizations _cupertino(String lang) {
  final create = lang == 'ml'
      ? CupertinoLocalizationMl.new
      : CupertinoLocalizationEn.new;
  return create(
    fullYearFormat: DateFormat.y(lang),
    dayFormat: DateFormat.d(lang),
    weekdayFormat: DateFormat.E(lang),
    mediumDateFormat: DateFormat.MMMEd(lang),
    singleDigitHourFormat: DateFormat('HH', lang),
    singleDigitMinuteFormat: DateFormat.m(lang),
    doubleDigitMinuteFormat: DateFormat('mm', lang),
    singleDigitSecondFormat: DateFormat.s(lang),
    decimalFormat: NumberFormat.decimalPattern(lang),
  );
}

WidgetsLocalizations _widgets(String lang) => lang == 'ml'
    ? const WidgetsLocalizationMl()
    : const WidgetsLocalizationEn();
