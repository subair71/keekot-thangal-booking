import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/core/utils/visit_clock.dart';
import 'package:keekot_thangal/features/demo/demo_app.dart';
import 'package:keekot_thangal/features/demo/demo_store.dart';

void main() {
  test(
    'local visitor booking and staff check-in share only sample data',
    () async {
      final store = DemoStore();
      addTearDown(store.dispose);
      final day = VisitClock.dayKey(
        VisitClock.now().add(const Duration(days: 1)),
      );
      final slot = (await store.availability(day)).slots
          .firstWhere((s) => s.accepts(2));
      final grant = await store.verifyPasscode('DEMO1234');
      final hold = await store.createHold(
        slot,
        2,
        'sample-hold',
        bookingToken: grant.token,
      );
      final id = await store.confirm(
        hold.id,
        'Sample guest',
        'Sample address',
        bookingToken: grant.token,
      );
      final booking = (await store.booking(id).first)!;
      expect(booking.visitDate, day);
      expect(
        (await store.validatePass(booking.qrToken, true))['valid'],
        isTrue,
      );
      expect((await store.booking(id).first)!.status, 'completed');
      expect((await store.validatePass('unrelated', true))['valid'], isFalse);
    },
  );

  testWidgets(
    'public demo opens with Firebase unavailable, switches roles and exits',
    (tester) async {
      await tester.pumpWidget(
        const AppSessionHost(
          unavailable: MaterialApp(home: Scaffold(body: DemoEntry())),
        ),
      );
      await tester.tap(find.text('Explore demo'));
      await tester.pumpAndSettle();
      expect(find.text('Exit demo'), findsOneWidget);
      await tester.tap(find.byTooltip('Choose demo role'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Administrator'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Administrator ▾'), findsOneWidget);
      await tester.tap(find.text('Exit demo'));
      await tester.pumpAndSettle();
      expect(find.text('Explore demo'), findsOneWidget);
    },
  );
}
