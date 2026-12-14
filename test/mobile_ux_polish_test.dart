import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';
import 'package:keekot_thangal/core/offline/pass_cache.dart';
import 'package:keekot_thangal/core/widgets/components.dart';
import 'package:keekot_thangal/core/widgets/feedback_widgets.dart';
import 'package:keekot_thangal/features/booking/domain/booking_models.dart';

import 'fixtures.dart';

void main() {
  tearDown(PassCache.clear);

  group('PassCache', () {
    test('round-trips an upcoming pass by id and pass token', () {
      final booking = sampleBooking(visitorName: 'Saved Visitor');
      PassCache.save(booking);
      final saved = PassCache.read(booking.id)!;
      expect(saved.visitorName, 'Saved Visitor');
      expect(saved.reference, booking.reference);
      expect(saved.qrToken, booking.qrToken);
      expect(saved.tokenLabel, booking.tokenLabel);
      expect(saved.visitors, booking.visitors);
      expect(PassCache.readAll().map((b) => b.id), [booking.id]);
    });

    test('drops cancelled passes and clears on sign-out', () {
      final booking = sampleBooking();
      PassCache.save(booking);
      final cancelled = VisitBooking.fromMap({
        ...booking.toCacheMap(),
        'status': 'cancelled',
      });
      PassCache.save(cancelled);
      expect(PassCache.read(booking.id), isNull);

      PassCache.save(booking);
      PassCache.clear();
      expect(PassCache.readAll(), isEmpty);
    });

    test('toCacheMap is the inverse of fromMap', () {
      final booking = sampleBooking();
      final copy = VisitBooking.fromMap(booking.toCacheMap());
      expect(copy.id, booking.id);
      expect(copy.startAt, booking.startAt);
      expect(copy.endAt, booking.endAt);
      expect(copy.status, booking.status);
      expect(copy.serviceStatus, booking.serviceStatus);
    });
  });

  Widget host(Widget child, {bool still = false}) => ProviderScope(
    child: MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        body: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: still),
            child: child,
          ),
        ),
      ),
    ),
  );

  testWidgets('toasts share one style per kind', (tester) async {
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => Column(
            children: [
              TextButton(
                onPressed: () => showSuccess(context, 'Saved'),
                child: const Text('success'),
              ),
              TextButton(
                onPressed: () => showError(context, 'Failed'),
                child: const Text('error'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('success'));
    await tester.pump();
    expect(find.text('Saved'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    final success = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(success.backgroundColor, SanctuaryPalette.primary);

    await tester.tap(find.text('error'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Failed'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('skeletons stay still when animations are disabled', (
    tester,
  ) async {
    await tester.pumpWidget(host(const SkeletonList(), still: true));
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonCard), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('success check renders without motion when reduced', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const Center(child: SuccessCheck()), still: true),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('offline banner is hidden while online', (tester) async {
    await tester.pumpWidget(host(const OfflineBanner()));
    await tester.pumpAndSettle();
    expect(
      find.text("You're offline. Saved passes are still available."),
      findsNothing,
    );
  });
}
