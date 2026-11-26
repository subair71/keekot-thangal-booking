import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/core/utils/visit_clock.dart';
import 'package:keekot_thangal/features/admin/presentation/admin_booking_list_row.dart';
import 'package:keekot_thangal/features/admin/presentation/admin_page.dart';
import 'package:keekot_thangal/features/booking/domain/booking_models.dart';

import 'fixtures.dart';
import 'mobile_route_audit_test.dart' show AuditAdmin, auditApp;
import 'navigation_drawer_test.dart' show revealNavigation;
import 'widget_test.dart' show capturePage;

VisitBooking previewBooking(int index, {String status = 'confirmed'}) {
  final day = VisitClock.today();
  return VisitBooking(
    id: 'preview-$index',
    reference: 'KT-${day.replaceAll('-', '')}-SAMPLE0000$index',
    visitorName: [
      'Sample Visitor A',
      'Sample Visitor B',
      'Sample Visitor C',
    ][index],
    visitorAddress: 'Sample address, Chavakkad',
    visitorPhone: '+91 ••••• 000${index + 1}',
    phoneMasked: '',
    visitDate: day,
    startTime: ['10:24', '10:48', '11:12'][index],
    endTime: ['10:36', '11:00', '11:24'][index],
    startAt: VisitClock.epoch(day, '10:24'),
    endAt: VisitClock.epoch(day, '11:24'),
    visitors: index == 1 ? 2 : 1,
    status: status,
    qrToken: '',
  );
}

class RecordingAdmin extends AuditAdmin {
  RecordingAdmin({this.completedLast = false, this.items});
  final List<VisitBooking>? items;
  final bool completedLast;
  final calls = <(String, String)>[];
  final requestedDates = <String>[];
  Completer<void>? pending;
  @override
  Stream<List<VisitBooking>> bookingsForDate(String date) {
    requestedDates.add(date);
    return Stream.value(
      items ??
          [
            previewBooking(0),
            previewBooking(1),
            previewBooking(
              2,
              status: completedLast ? 'completed' : 'confirmed',
            ),
          ],
    );
  }

  @override
  Future<void> setBookingStatus(String id, String status) async {
    calls.add((id, status));
    await pending?.future;
  }
}

class RefreshableOverview extends AuditAdmin {
  int bookingsToday = 31;

  @override
  Future<Map<String, int>> dashboard() async => {
    'bookingsToday': bookingsToday,
    'visitorsToday': 11,
    'upcoming': 10,
    'availableSlots': 0,
    'fullSlots': 10,
    'cancelled': 0,
  };
}

class RecordingBookings extends FakeBookings {
  final cancellations = <(String, String)>[];
  @override
  Future<void> cancel(String id, String reason) async {
    cancellations.add((id, reason));
  }
}

Future<void> openActions(
  WidgetTester tester,
  int index, {
  String language = 'en',
}) async {
  final row = find.byKey(ValueKey('preview-$index'));
  if (row.evaluate().isEmpty) {
    final scrollable = find.byType(Scrollable).first;
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(row, 250, scrollable: scrollable);
  }
  final menu = find.descendant(
    of: row,
    matching: find.byTooltip(
      language == 'ml'
          ? translateMalayalam('Booking actions')
          : 'Booking actions',
    ),
  );
  if (menu.hitTestable().evaluate().isEmpty) {
    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
  }
  await tester.tap(menu);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    for (final font in {
      'Playfair Display': 'PlayfairDisplay.ttf',
      'Plus Jakarta Sans': 'PlusJakartaSans.ttf',
      'Noto Sans Malayalam': 'NotoSansMalayalam.ttf',
    }.entries) {
      await (FontLoader(
        font.key,
      )..addFont(rootBundle.load('assets/fonts/${font.value}'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  testWidgets('single screen booking redesign preview and filters', (
    tester,
  ) async {
    final admin = RecordingAdmin(
      items: [
        previewBooking(0, status: 'expired'),
        previewBooking(1),
      ],
    );
    await auditApp(tester, '/admin/bookings', width: 390, admin: admin);
    tester.view.physicalSize = const Size(390, 1340);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await capturePage(tester, 'admin_bookings_redesign_full');
    await tester.tap(find.byKey(const ValueKey('booking-filter-expired')));
    await tester.pumpAndSettle();
    expect(find.text('Sample Visitor A'), findsOneWidget);
    expect(find.text('Sample Visitor B'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('booking-filter-all')));
    await tester.enterText(
      find.byKey(const ValueKey('booking-search')),
      'Sample Visitor B',
    );
    await tester.pumpAndSettle();
    expect(find.text('Sample Visitor A'), findsNothing);
    expect(find.byKey(const ValueKey('preview-1')), findsOneWidget);
    // Opening and closing navigation must not reset the current search.
    await tester.tap(find.byKey(const ValueKey('header-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('close-navigation')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('preview-1')), findsOneWidget);
    expect(find.text('Sample Visitor A'), findsNothing);
    final currentDay = admin.requestedDates.last;
    await tester.tap(find.byKey(const ValueKey('booking-previous-day')));
    await tester.pumpAndSettle();
    expect(
      admin.requestedDates.last,
      VisitClock.dayKey(
        DateTime.parse(currentDay).subtract(const Duration(days: 1)),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('booking-next-day')));
    await tester.pumpAndSettle();
    expect(admin.requestedDates.last, currentDay);
    await tester.tap(find.byKey(const ValueKey('booking-export')));
    await tester.pumpAndSettle();
    expect(find.text('Download PDF'), findsOneWidget);
    await tester.tap(find.text('Excel workbook'));
    await tester.pumpAndSettle();
    expect(find.text('Download Excel'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('preview-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byKey(const ValueKey('booking-search')), '');
    // Booking controls remain visible without the dashboard menu above them.
    expect(
      find.byKey(const ValueKey('admin-dashboard-navigation')),
      findsNothing,
    );
    expect(
      find.byKey(const PageStorageKey('booking-administration-menu')),
      findsNothing,
    );
    tester.view.physicalSize = const Size(390, 900);
    await tester.pumpAndSettle();
    await capturePage(tester, 'admin_bookings_redesign_phone');
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile overview precedes shortcuts and refreshes its counts', (
    tester,
  ) async {
    final admin = RefreshableOverview();
    await auditApp(tester, '/admin', width: 393, admin: admin);
    tester.view.physicalSize = const Size(393, 852);
    await tester.pumpAndSettle();
    final overview = find.text('Bookings today');
    final gate = find.byKey(const ValueKey('admin-destination-gate'));
    final bookings = find.byKey(const ValueKey('admin-destination-bookings'));
    expect(
      tester.getTopLeft(overview).dy,
      lessThan(tester.getTopLeft(gate).dy),
    );
    expect(tester.getSize(gate).width, equals(tester.getSize(bookings).width));
    expect(find.text('31'), findsOneWidget);
    await capturePage(tester, 'admin_dashboard_phone');
    admin.bookingsToday = 42;
    await tester.tap(find.byTooltip('Refresh overview'));
    await tester.pumpAndSettle();
    expect(find.text('42'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('mobile dashboard reflows Malayalam shortcuts at large text', (
    tester,
  ) async {
    await auditApp(tester, '/admin', width: 320, language: 'ml', scale: 1.6);
    final bookings = find.byKey(const ValueKey('admin-destination-bookings'));
    final slots = find.byKey(const ValueKey('admin-destination-slots'));
    expect(tester.getTopLeft(bookings).dx, tester.getTopLeft(slots).dx);
    expect(
      tester.getTopLeft(slots).dy,
      greaterThan(tester.getTopLeft(bookings).dy),
    );
    await tester.ensureVisible(slots);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
    'dashboard links use existing routes and drawer returns to dashboard',
    (tester) async {
      final container = await auditApp(tester, '/admin', width: 390);
      tester.view.physicalSize = const Size(390, 1400);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('admin-dashboard-navigation')),
        findsOneWidget,
      );
      expect(find.text('Bookings today'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      await capturePage(tester, 'admin_dashboard');
      tester.view.physicalSize = const Size(390, 900);
      await tester.pumpAndSettle();

      for (final destination in [
        'nikah',
        'visitor-history',
        'bookings',
        'slots',
        'gate',
        'notices',
        'khadims',
        'assignments',
        'availability',
        'settings',
      ]) {
        var link = find.byKey(ValueKey('admin-destination-$destination'));
        if (link.evaluate().isEmpty) {
          await tester.tap(find.byKey(const ValueKey('header-menu')));
          await tester.pumpAndSettle();
          link = find.byKey(ValueKey('navigation-route-/admin/$destination'));
          await revealNavigation(tester, link);
        }
        await tester.ensureVisible(link);
        await tester.pumpAndSettle();
        await tester.tap(link);
        await tester.pumpAndSettle();
        expect(
          container
              .read(routerProvider)
              .routeInformationProvider
              .value
              .uri
              .path,
          '/admin/$destination',
        );
        expect(
          find.byKey(const ValueKey('admin-dashboard-navigation')),
          findsNothing,
        );
        expect(
          find.byKey(const PageStorageKey('booking-administration-menu')),
          findsNothing,
        );
        // Keep the actual screen controls mounted beneath the navigation page.
        await tester.tap(find.byKey(const ValueKey('header-menu')));
        await tester.pumpAndSettle();
        final dashboard = find.widgetWithText(ListTile, 'Dashboard');
        await revealNavigation(tester, dashboard);
        await tester.tap(dashboard);
        await tester.pumpAndSettle();
        expect(
          container
              .read(routerProvider)
              .routeInformationProvider
              .value
              .uri
              .path,
          '/admin',
        );
        expect(
          find.byKey(const ValueKey('admin-dashboard-navigation')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'booking menus update the selected booking and disable while saving',
    (tester) async {
      final admin = RecordingAdmin(completedLast: true);
      await auditApp(tester, '/admin/bookings', admin: admin);
      expect(find.text('Mark attended'), findsNothing);

      admin.pending = Completer<void>();
      await openActions(tester, 1);
      for (final label in ['Mark attended', 'Mark no-show', 'Cancel booking']) {
        expect(find.text(label), findsOneWidget);
      }
      await tester.tap(find.text('Mark attended'));
      await tester.pumpAndSettle();
      expect(admin.calls, [('preview-1', 'completed')]);
      expect(
        tester
            .widgetList<PopupMenuButton<String>>(
              find.byType(PopupMenuButton<String>),
            )
            .every((menu) => !menu.enabled),
        isTrue,
      );
      admin.pending!.complete();
      await tester.pumpAndSettle();
      await openActions(tester, 0);
      await tester.tap(find.text('Mark no-show'));
      await tester.pumpAndSettle();
      expect(admin.calls.last, ('preview-0', 'noShow'));
      final completed = find.byKey(const ValueKey('preview-2'));
      await tester.scrollUntilVisible(
        completed,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.descendant(
          of: completed,
          matching: find.byTooltip('Booking actions'),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cancel menu keeps confirmation and cancels the selected booking only',
    (tester) async {
      final bookings = RecordingBookings();
      await auditApp(
        tester,
        '/admin/bookings',
        admin: RecordingAdmin(),
        bookings: bookings,
      );
      await openActions(tester, 1);
      await tester.tap(find.text('Cancel booking'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel this booking?'), findsOneWidget);
      expect(bookings.cancellations, isEmpty);
      await tester.tap(find.text('Keep booking'));
      await tester.pumpAndSettle();
      expect(bookings.cancellations, isEmpty);
      await openActions(tester, 1);
      await tester.tap(find.text('Cancel booking'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel booking'));
      await tester.pumpAndSettle();
      expect(bookings.cancellations, [
        ('preview-1', 'Cancelled by administration'),
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '1000 bookings build only viewport rows and search every record',
    (tester) async {
      final sample = previewBooking(0);
      final items = List.generate(
        1000,
        (index) => VisitBooking(
          id: 'bulk-$index',
          reference: 'REF-$index',
          visitorName: 'Visitor $index',
          phoneMasked: '',
          visitorPhone: '+91 00000 ${index.toString().padLeft(5, '0')}',
          visitDate: sample.visitDate,
          startTime: sample.startTime,
          endTime: sample.endTime,
          startAt: sample.startAt,
          endAt: sample.endAt,
          visitors: 1,
          status: 'confirmed',
          qrToken: '',
        ),
      );
      final admin = RecordingAdmin(items: items);
      await auditApp(tester, '/admin/bookings', admin: admin);
      await Scrollable.ensureVisible(
        tester.element(find.byType(AdminBookings)),
      );
      await tester.pumpAndSettle();
      final count = find.byType(AdminBookingListRow).evaluate().length;
      expect(count, greaterThan(0));
      expect(count, lessThan(12));
      debugPrint('Booking viewport: $count rows built out of 1000 records.');
      expect(find.text('Visitor 999'), findsNothing);
      final search = find.byType(TextField).first;
      await tester.ensureVisible(search);
      await tester.enterText(search, 'Visitor 999');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('bulk-999')), findsOneWidget);
      expect(find.byType(AdminBookingListRow), findsOneWidget);
      await tester.tap(find.byTooltip('Booking actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark attended'));
      await tester.pumpAndSettle();
      expect(admin.calls, [('bulk-999', 'completed')]);
      await tester.enterText(search, '00000 00500');
      await tester.pumpAndSettle();
      expect(find.text('Visitor 500'), findsOneWidget);
      await tester.enterText(search, 'REF-250');
      await tester.pumpAndSettle();
      expect(find.text('Visitor 250'), findsOneWidget);
      await tester.enterText(search, 'no match');
      await tester.pumpAndSettle();
      expect(find.text('No matching bookings'), findsOneWidget);
      await tester.enterText(search, '');
      await tester.pumpAndSettle();
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      scrollable.position.jumpTo(10000);
      await tester.pumpAndSettle();
      expect(find.byType(AdminBookingListRow).evaluate().length, lessThan(12));
      expect(find.text('Visitor 0'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final spec in [
    (390.0, 'en', 1.0),
    (320.0, 'ml', 2.0),
    (1280.0, 'en', 1.0),
  ]) {
    testWidgets(
      'compact booking list and menu at ${spec.$1} ${spec.$2} scale ${spec.$3}',
      (tester) async {
        debugDisableShadows = false;
        try {
          await auditApp(
            tester,
            '/admin/bookings',
            width: spec.$1,
            language: spec.$2,
            scale: spec.$3,
            admin: RecordingAdmin(),
          );
          if (find.byType(AdminBookings).evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              find.byType(AdminBookings),
              300,
              scrollable: find.byType(Scrollable).first,
            );
          }
          await Scrollable.ensureVisible(
            tester.element(find.byType(AdminBookings)),
            alignment: 0,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (spec.$1 == 390) {
            await capturePage(tester, 'booking_list_mobile');
          }
          await openActions(tester, 0, language: spec.$2);
          expect(tester.takeException(), isNull);
          expect(
            find.text(
              spec.$2 == 'ml'
                  ? translateMalayalam('Cancel booking')
                  : 'Cancel booking',
            ),
            findsOneWidget,
          );
          if (spec.$1 == 390) {
            await capturePage(tester, 'booking_list_menu_mobile');
          }
        } finally {
          debugDisableShadows = true;
        }
      },
    );
  }
}
