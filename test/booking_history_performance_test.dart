import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/features/authentication/domain/auth_repository.dart';
import 'package:keekot_thangal/features/booking/domain/booking_models.dart';
import 'package:keekot_thangal/features/my_bookings/presentation/my_bookings_page.dart';
import 'package:keekot_thangal/features/notifications/domain/notification_repository.dart';

import 'fixtures.dart';
import 'navigation_drawer_test.dart' show NavigationNotices;
import 'widget_test.dart' show pumpPage;

class CountingHistory extends FakeBookings {
  final users = <String>[];

  @override
  Stream<List<VisitBooking>> bookings(String uid) {
    users.add(uid);
    return Stream.value([sampleBooking(visitorName: uid)]);
  }
}

class CountingNotices extends NavigationNotices {
  final users = <String>[];

  @override
  Stream<List<VisitNotice>> notices(String uid) {
    users.add(uid);
    return Stream.value([VisitNotice(uid, uid, '', 'sample', false)]);
  }
}

void main() {
  test(
    'account streams keep their subscription across token refreshes',
    () async {
      final changes = StreamController<AppUser?>.broadcast();
      final history = CountingHistory();
      final notices = CountingNotices();
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith((ref) => changes.stream),
          bookingRepositoryProvider.overrideWithValue(history),
          notificationRepositoryProvider.overrideWithValue(notices),
        ],
      );
      Future<void> settle() async {
        await Future<void>.delayed(Duration.zero);
        await container.pump();
        await Future<void>.delayed(Duration.zero);
      }

      try {
        container.listen(myBookingsProvider, (_, _) {}, fireImmediately: true);
        container.listen(noticesProvider, (_, _) {}, fireImmediately: true);
        await settle();
        changes.add(const AppUser('first', '+919999999999'));
        await settle();
        expect(history.users, ['first']);
        expect(notices.users, ['first']);

        // The same UID receives a new AppUser during an ID-token refresh.
        changes.add(AppUser('first', '+919999999999'));
        await settle();
        expect(history.users, ['first']);
        expect(notices.users, ['first']);

        changes.add(null);
        await settle();
        expect(container.read(myBookingsProvider).asData?.value, isEmpty);
        expect(container.read(noticesProvider).asData?.value, isEmpty);

        changes.add(const AppUser('second', '+919999999998'));
        await settle();
        expect(history.users, ['first', 'second']);
        expect(notices.users, ['first', 'second']);
        expect(
          container.read(myBookingsProvider).asData?.value.single.visitorName,
          'second',
        );
        expect(
          container.read(noticesProvider).asData?.value.single.id,
          'second',
        );
      } finally {
        container.dispose();
        await changes.close();
      }
    },
  );

  testWidgets('booking history builds visible cards and reaches distant rows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sample = sampleBooking();
    final bookings = List.generate(
      100,
      (index) => VisitBooking(
        id: 'booking-$index',
        reference: 'Reference-$index',
        visitorName: sample.visitorName,
        phoneMasked: sample.phoneMasked,
        visitDate: sample.visitDate,
        startTime: sample.startTime,
        endTime: sample.endTime,
        startAt: sample.startAt,
        endAt: sample.endAt,
        visitors: sample.visitors,
        status: 'completed',
        qrToken: sample.qrToken,
      ),
    );
    await pumpPage(
      tester,
      const MyBookingsPage(),
      bookings: FakeBookings(items: bookings),
    );
    expect(find.text('No upcoming bookings'), findsOneWidget);
    await tester.tap(find.text('Past bookings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('booking-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('booking-99')), findsNothing);
    expect(find.text('View booking').evaluate().length, lessThan(10));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('booking-99')),
      650,
      maxScrolls: 100,
    );
    expect(find.byKey(const ValueKey('booking-99')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
