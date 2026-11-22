import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/features/booking/presentation/mobile_visit_calendar.dart';

void main() {
  test('civil Hijri display crosses month and year boundaries', () {
    expect(civilHijri(DateTime.utc(2024, 7, 8)), (
      year: 1446,
      month: 1,
      day: 1,
    ));
    expect(civilHijri(DateTime.utc(2026, 11, 22)), (
      year: 1448,
      month: 6,
      day: 11,
    ));
    expect(civilHijri(DateTime.utc(2027, 1, 1)), (
      year: 1448,
      month: 7,
      day: 22,
    ));
  });
}
