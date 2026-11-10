import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/core/utils/visit_clock.dart';
import 'package:keekot_thangal/features/admin/presentation/admin_booking_list_row.dart';
import 'package:keekot_thangal/features/admin/presentation/admin_page.dart';
import 'package:keekot_thangal/features/booking/domain/booking_models.dart';

import 'fixtures.dart';
import 'mobile_route_audit_test.dart' show AuditAdmin, auditApp;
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
  RecordingAdmin({this.completedLast = false});
  final bool completedLast;
  final calls = <(String, String)>[];
  Completer<void>? pending;
  @override
  Stream<List<VisitBooking>> bookingsForDate(String date) => Stream.value([
    previewBooking(0),
    previewBooking(1),
    previewBooking(2, status: completedLast ? 'completed' : 'confirmed'),
  ]);
  @override
  Future<void> setBookingStatus(String id, String status) async {
    calls.add((id, status));
    await pending?.future;
  }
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
  final menu = find
      .byTooltip(
        language == 'ml'
            ? translateMalayalam('Booking actions')
            : 'Booking actions',
      )
      .at(index);
  if (menu.hitTestable().evaluate().isEmpty) {
    await tester.ensureVisible(menu);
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

  testWidgets(
    'booking menus update the selected booking and disable while saving',
    (tester) async {
      final admin = RecordingAdmin(completedLast: true);
      await auditApp(tester, '/admin/bookings', admin: admin);
      expect(find.byType(AdminBookingListRow), findsNWidgets(3));
      expect(find.byTooltip('Booking actions'), findsNWidgets(2));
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
