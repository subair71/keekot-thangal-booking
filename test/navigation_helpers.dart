import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Exercise the same language controls visitors use in the navigation drawer.
Future<void> selectDrawerLanguage(WidgetTester tester, String language) async {
  await tester.tap(find.byKey(const ValueKey('header-menu')));
  await tester.pumpAndSettle();
  final choice = find.byKey(ValueKey('navigation-language-$language'));
  if (choice.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      choice,
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('navigation-links')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await tester.ensureVisible(choice);
  await tester.pumpAndSettle();
  await tester.tap(choice);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('close-navigation')));
  await tester.pumpAndSettle();
}

Future<void> acknowledgeVisitNotice(WidgetTester tester) async {
  final checkbox = find.byKey(const ValueKey('visit-notice-acknowledge'));
  expect(checkbox, findsOneWidget);
  await tester.ensureVisible(checkbox);
  await tester.tap(checkbox);
  await tester.pumpAndSettle();
  final proceed = find.byKey(const ValueKey('visit-notice-continue'));
  await tester.ensureVisible(proceed);
  await tester.tap(proceed);
  await tester.pumpAndSettle();
  await enterBookingPasscode(tester);
}

Future<void> enterBookingPasscode(WidgetTester tester) async {
  final field = find.byKey(const ValueKey('visitor-booking-passcode'));
  await tester.ensureVisible(field);
  await tester.enterText(field, 'TESTCODE');
  final button = find.byKey(const ValueKey('verify-booking-passcode'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}
