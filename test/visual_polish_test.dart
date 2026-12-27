import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';
import 'package:keekot_thangal/core/widgets/components.dart';

import 'mobile_route_audit_test.dart' show auditApp;

void main() {
  final phone = TargetPlatformVariant.only(TargetPlatform.android);

  Future<void> pump(WidgetTester t, Widget child) => t.pumpWidget(
    MaterialApp(
      theme: mobileSanctuaryTheme(buildTheme(), language: 'en'),
      home: MediaQuery(
        data: const MediaQueryData(size: Size(360, 700)),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 300, child: child),
          ),
        ),
      ),
    ),
  );

  testWidgets('a booking reference stays on one line', (t) async {
    await pump(t, const DetailRow('Booking reference', 'KT-20261126-000001'));
    expect(t.getSize(find.text('KT-20261126-000001')).height, lessThan(24));
    expect(t.takeException(), isNull);
  }, variant: phone);

  testWidgets('raw booking states read as words', (t) async {
    await pump(t, const StatusBadge('confirmed'));
    expect(find.text('Confirmed'), findsOneWidget);
  }, variant: phone);

  testWidgets('the hidden SMS field draws no border behind its boxes', (
    t,
  ) async {
    await auditApp(t, '/login', width: 390, height: 710);
    await t.enterText(find.byType(TextField).first, '+919999900001');
    await t.ensureVisible(find.byType(CheckboxListTile));
    await t.tap(find.byType(CheckboxListTile));
    await t.pumpAndSettle();
    final send = find.text('Send verification code');
    await t.ensureVisible(send);
    await t.tap(send);
    await t.pumpAndSettle();
    final field = t.widget<TextField>(find.byType(TextField).last);
    expect(field.decoration!.focusedBorder, InputBorder.none);
    expect(field.decoration!.enabledBorder, InputBorder.none);
  }, variant: phone);
}
