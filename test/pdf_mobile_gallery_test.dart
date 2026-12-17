import 'navigation_helpers.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:keekot_thangal/core/utils/visit_clock.dart';
import 'package:keekot_thangal/features/admin/data/visitor_history_pdf.dart';
import 'package:keekot_thangal/features/admin/domain/visitor_history_entry.dart';
import 'package:keekot_thangal/features/authentication/domain/auth_repository.dart';
import 'package:keekot_thangal/features/booking/domain/booking_models.dart';
import 'package:keekot_thangal/features/my_bookings/data/pass_download.dart';
import 'package:keekot_thangal/features/nikah/domain/nikah_models.dart';
import 'package:keekot_thangal/features/notifications/domain/notification_repository.dart';
import 'fixtures.dart';
import 'package:keekot_thangal/features/booking/presentation/slot_card.dart';
import 'mobile_route_audit_test.dart'
    show auditApp, AuditAdmin, AuditNotifications;
import 'nikah_test.dart' show FakeNikah;
import 'widget_test.dart' show capturePage;

const _visitor = AppUser('visitor', '+919999900001');
const _khadim = AppUser(
  'demo-khadim',
  '+919999900002',
  khadim: true,
  permissions: ['bookings', 'gate'],
);
const _admin = AppUser('demo-admin', '+919999900003', admin: true);

VisitBooking _booking(String status, {bool staff = false}) {
  final day = VisitClock.dayKey(
    VisitClock.now().add(Duration(days: status == 'completed' ? -1 : 1)),
  );
  return VisitBooking(
    id: 'sample',
    reference: 'KT-20261126-000001',
    visitorName: 'Amina M.',
    visitorAddress: 'Chavakkad, Kerala',
    visitorPhone: '+919999900001',
    phoneMasked: '+91 ••••• 0001',
    visitDate: day,
    startTime: '09:20',
    endTime: '09:30',
    startAt: VisitClock.epoch(day, '09:20'),
    endAt: VisitClock.epoch(day, '09:30'),
    visitors: 2,
    status: status,
    qrToken: 'abcdefghijklmnopqrstuvwxyz0123456789ABCDEFG',
    tokenStart: 12,
    tokenEnd: 13,
    bookingSource: staff ? 'staff' : 'self',
    bookedByRole: staff ? 'khadim' : 'visitor',
    bookedByName: staff ? 'Abdullah' : '',
    khadimName: 'Abdullah',
  );
}

class _GalleryBookings extends FakeBookings {
  _GalleryBookings(this.panel)
    : super(
        items: [
          _booking(
            panel == 'V26'
                ? 'cancelled'
                : panel == 'V16'
                ? 'completed'
                : 'confirmed',
            staff: panel == 'K08',
          ),
        ],
      );
  final String panel;
  @override
  Stream<BookingConfiguration> watchConfiguration() => Stream.value(
    BookingConfiguration.fromMap({
      ...testConfig.toMap(),
      'slotDurationMinutes': 10,
      'homeNotice': {
        'active': true,
        'visitDate': _booking('confirmed').visitDate,
        'reason': 'Check the date and time on your pass before you travel.',
      },
    }),
  );
  @override
  Future<Availability> availability(String day) async {
    if (panel == 'V24') {
      return const Availability(
        [],
        0,
        closed: true,
        reason: 'No visit times are available on this date.',
      );
    }
    final config = await watchConfiguration().first;
    final slots = const SlotGenerator().generate(day, config);
    final available = slots
        .where((s) => s.status == SlotStatus.available)
        .toList();
    if (['V06', 'V07'].contains(panel) && available.length >= 6) {
      final s = available[4];
      slots[slots.indexOf(s)] = VisitSlot(
        id: s.id,
        visitDate: day,
        startTime: s.startTime,
        endTime: s.endTime,
        startAt: s.startAt,
        endAt: s.endAt,
        remaining: 0,
        capacity: s.capacity,
        status: SlotStatus.full,
      );
    }
    return Availability(slots, DateTime.now().millisecondsSinceEpoch);
  }

  @override
  Future<SlotHold?> activeHold() async => panel == 'S03'
      ? SlotHold(
          id: 'expired',
          slotId: 'past',
          visitDate: _booking('confirmed').visitDate,
          startTime: '09:20',
          endTime: '09:30',
          visitors: 2,
          expiresAt: 1,
          serverNow: 1000,
        )
      : super.activeHold();
}

final _history = [
  for (final status in ['confirmed', 'completed', 'cancelled'])
    VisitorHistoryEntry(
      id: 'visit-$status',
      date: _booking(status).visitDate,
      startTime: '09:20',
      visitorName: 'Amina M.',
      reference:
          'KT-0${['confirmed', 'completed', 'cancelled'].indexOf(status) + 126}',
      visitors: status == 'confirmed' ? 2 : 1,
      status: status,
    ),
];

class _GalleryAdmin extends AuditAdmin {
  _GalleryAdmin(this.panel);
  final String panel;
  int writes = 0;
  @override
  Future<void> updateSlots(Map<String, dynamic> change) async {
    if (panel == 'A14' && ++writes == 2) {
      throw StateError('A confirmed visit overlaps this time.');
    }
  }

  @override
  Future<List<VisitorHistoryEntry>> visitorHistory(String phone) async =>
      _history;
  @override
  Future<Map<String, dynamic>> validatePass(String token, bool checkIn) async =>
      {
        'valid': panel != 'S04',
        'status': checkIn || panel == 'S04' ? 'completed' : 'confirmed',
        'visitorName': 'Amina M.',
        'visitors': 2,
        'bookingReference': 'KT-20261126-000001',
        'visitDate': VisitClock.today(),
        'startTime': '09:20',
        'endTime': '09:30',
        'message': panel == 'S04'
            ? 'This pass has already been used.'
            : 'Valid for entry',
      };
}

class _Notices extends AuditNotifications {
  @override
  Stream<List<VisitNotice>> notices(String uid) => Stream.value([
    const VisitNotice(
      'notice',
      'Visit confirmed',
      'Your visitor pass is ready.',
      'sample',
      false,
    ),
  ]);
}

class _Profiles extends FakeNikah {
  @override
  Future<NikahMap> call(String op, [NikahMap v = const {}]) async {
    if (op == 'contacts') {
      return {
        'items': [
          {
            'profileId': 'NK-DEMO11',
            'displayName': 'Amina',
            'requestId': 'demo-contact',
            'status': 'pending',
          },
        ],
      };
    }
    if (op == 'reports') {
      return {
        'items': [
          {
            'profileId': 'NK-DEMO11',
            'displayName': 'Demo profile',
            'reportId': 'demo-report',
            'reason': 'Review profile information',
          },
        ],
      };
    }
    return super.call(op, v);
  }
}

const routes = {
  'V02': '/',
  'V03': '/',
  'V04': '/',
  'V05': '/',
  'V06': '/',
  'V07': '/book',
  'V08': '/book',
  'V09': '/login',
  'V10': '/login',
  'V11': '/book/confirmation',
  'V12': '/book/success/sample',
  'V13': '/my-bookings',
  'V14': '/booking/sample',
  'V15': '/booking/sample',
  'V16': '/my-bookings',
  'V17': '/information',
  'V18': '/faq',
  'V19': '/contact',
  'V20': '/contact',
  'V21': '/videos',
  'V22': '/?section=remembrance',
  'V23': '/notifications',
  'V24': '/book',
  'V25': '/pass/sample',
  'V26': '/booking/sample',
  'K01': '/khadim/login',
  'K02': '/khadim',
  'K03': '/khadim',
  'K04': '/khadim',
  'K05': '/khadim/availability',
  'K06': '/khadim/availability',
  'K07': '/book/confirmation',
  'K08': '/book/success/sample',
  'K09': '/khadim',
  'K10': '/admin/gate',
  'A01': '/admin/login',
  'A02': '/admin',
  'A03': '/admin/bookings',
  'A04': '/admin/bookings',
  'A05': '/admin/visitor-history',
  'A06': '/admin/visitor-history',
  'A07': '/admin/assignments',
  'A08': '/admin/assignments',
  'A09': '/admin/khadims',
  'A10': '/admin/khadims',
  'A11': '/admin/availability',
  'A12': '/admin/slots',
  'A13': '/admin/slots',
  'A14': '/admin/slots',
  'A15': '/admin/settings',
  'A16': '/admin/notices',
  'A17': '/admin/gate',
  'A18': '/admin/gate',
  'A19': '/admin',
  'A20': '/book/confirmation',
  'N01': '/nikah',
  'N02': '/nikah',
  'N03': '/nikah/register',
  'N04': '/nikah/register',
  'N05': '/nikah/register',
  'N06': '/nikah/register',
  'N07': '/nikah/register',
  'N08': '/nikah/my-profile',
  'N09': '/nikah/matches',
  'N10': '/nikah/profiles/NK-DEMO11',
  'N11': '/nikah/contacts',
  'N12': '/nikah/contacts',
  'N13': '/admin/nikah',
  'N14': '/admin/nikah?queue=pending',
  'N15': '/admin/nikah/review/NK-DEMO01',
  'N16': '/admin/nikah?queue=reports',
  'N17': '/admin/nikah/new',
  'N18': '/admin/nikah/edit/NK-DEMO01',
  'N19': '/nikah',
  'N20': '/nikah/profiles/NK-DEMO11',
  'S01': '/admin',
  'S02': '/missing-page',
  'S03': '/book/confirmation',
  'S04': '/admin/gate',
};
void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    for (final pair in {
      'Plus Jakarta Sans': 'PlusJakartaSans',
      'Noto Sans Malayalam': 'NotoSansMalayalam',
      'Newsreader': 'Newsreader',
      'Playfair Display': 'PlayfairDisplay',
    }.entries) {
      await (FontLoader(
        pair.key,
      )..addFont(rootBundle.load('assets/fonts/${pair.value}.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final item in routes.entries) {
    final id = item.key, route = item.value;
    testWidgets('PDF panel $id', (t) async {
      final role = id.startsWith('K')
          ? _khadim
          : id.startsWith('A') || route.startsWith('/admin') && id != 'S01'
          ? _admin
          : _visitor;
      await auditApp(
        t,
        route,
        width: 390,
        height: 710,
        gallery: true,
        scheduleClock: () => DateTime.fromMillisecondsSinceEpoch(
          VisitClock.epoch(VisitClock.today(), '06:00'),
        ),
        language: id == 'V04' ? 'ml' : 'en',
        account: role,
        bookings: _GalleryBookings(id),
        admin: _GalleryAdmin(id),
        nikahEnabled: id.startsWith('N') && id != 'N01',
        nikah: _Profiles(),
        notifications: _Notices(),
      );
      Future<void> show(Finder finder) async {
        // Taller premium headings can leave lazily built rows off screen.
        final list = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        if (finder.evaluate().isEmpty && list.evaluate().isNotEmpty) {
          await t.scrollUntilVisible(finder, 200, scrollable: list.first);
        }
        expect(finder, findsAtLeastNWidgets(1));
        await t.ensureVisible(finder.first);
        await t.pumpAndSettle();
      }

      Future<void> tap(Finder finder) async {
        await show(finder);
        await t.tap(finder.first);
        await t.pumpAndSettle();
      }

      Finder key(String name) => find.byKey(ValueKey(name));
      Future<void> top() async {
        final f = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        if (f.evaluate().isNotEmpty) {
          t.state<ScrollableState>(f.first).position.jumpTo(0);
          await t.pumpAndSettle();
        }
      }

      switch (id) {
        case 'V03':
        case 'K09':
        case 'A19':
          await tap(key('header-menu'));
        case 'V05':
        case 'V06':
          await tap(key('bottom-navigation-/book'));
          if (id == 'V06') {
            await tap(key('visit-notice-acknowledge'));
            await tap(key('visit-notice-continue'));
            await enterBookingPasscode(t);
            await tap(find.byType(SlotCard).at(2));
            await top();
          }
        case 'V07':
          await tap(find.byType(SlotCard).at(2));
          await top();
        case 'V08':
          await tap(find.text('Calendar'));
        case 'V10':
          await t.enterText(find.byType(TextField).first, '+919999900001');
          await tap(find.byType(CheckboxListTile));
          await tap(find.text('Send verification code'));
        case 'V15':
          await tap(find.text('Cancel booking'));
        case 'V25':
          await tap(find.text('Download PDF'));
        case 'V16':
          await tap(find.text('Past bookings'));
        case 'V18':
          await tap(find.text('Where can I find my entry pass?'));
        case 'V20':
          await tap(find.text('Send an enquiry'));
          expect(find.byType(TextFormField), findsWidgets);
        case 'V24':
          await show(find.text('No visits on this date'));
        case 'K03':
          await tap(key('assigned-visit-demo-1'));
          expect(find.text('Start visit'), findsOneWidget);
        case 'K04':
          await tap(key('assigned-visit-demo-2'));
          expect(find.text('Complete visit'), findsOneWidget);
        case 'K06':
          await tap(find.text('Available within working hours'));
          expect(
            find.text('Flag affected visits for admin review'),
            findsOneWidget,
          );
          await top();
        case 'K10':
        case 'A18':
        case 'S04':
          await t.enterText(
            find.byType(TextField).first,
            _booking('confirmed').qrToken,
          );
          await tap(
            find.text(id == 'A18' ? 'Verify and confirm visit' : 'Check pass'),
          );
          await show(
            find.text(
              id == 'S04'
                  ? 'Pass already used'
                  : id == 'A18'
                  ? 'Visit confirmed'
                  : 'Valid for entry',
            ),
          );
        case 'A04':
          await tap(key('booking-export'));
        case 'A05':
        case 'A06':
          await t.enterText(find.byType(TextField).first, '9999900001');
          await tap(find.text('Find bookings'));
          if (id == 'A06') await tap(find.text('Download history PDF'));
        case 'A08':
          await tap(find.text('Assign Khadim'));
        case 'A09':
          expect(find.text('Edit Khadim'), findsWidgets);
        case 'A10':
          await tap(find.text('Edit Khadim'));
          await top();
        case 'A12':
          await tap(find.text('Hours for a specific date'));
          expect(find.text('Hours for one date'), findsOneWidget);
        case 'A14':
          await tap(find.byType(FilterChip).at(0));
          await tap(find.byType(FilterChip).at(2));
          final reason = find.widgetWithText(TextFormField, 'Reason');
          await show(reason);
          await t.enterText(reason, 'Scheduled work');
          await tap(find.text('Block selected dates / slots'));
          expect(find.text('Retry failed changes'), findsOneWidget);
          await top();
        case 'A13':
          await show(find.text('Entire selected days'));
        case 'N04':
        case 'N05':
        case 'N06':
        case 'N07':
          final number = int.parse(id.substring(1)) - 3;
          for (var i = 0; i < number; i++) {
            await tap(find.text('Continue'));
          }
          await top();
          expect(find.text(nikahSteps[number]), findsWidgets);
        case 'N12':
          await tap(find.text('Accept & choose details'));
        case 'N16':
          await tap(find.text('Resolve report'));
        case 'N19':
          await tap(find.text('Search & filters'));
          await t.enterText(
            find.widgetWithText(TextFormField, 'Minimum age'),
            '25',
          );
          await t.enterText(
            find.widgetWithText(TextFormField, 'Maximum age'),
            '36',
          );
        case 'N20':
          await tap(find.text('Report profile'));
      }
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await capturePage(t, 'panel_$id');
      if (id == 'N19') {
        await tap(find.text('Search'));
        expect(find.text('Browse Profiles'), findsOneWidget);
        await tap(find.text('Search & filters'));
        expect(find.text('25'), findsOneWidget);
        await tap(find.text('Clear filters'));
        expect(find.text('25'), findsNothing);
      }
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
    });
  }
  for (final language in ['en', 'ml']) {
    testWidgets('Long form scrolls above keyboard in $language', (t) async {
      await auditApp(
        t,
        '/book/confirmation',
        width: 360,
        gallery: true,
        language: language,
        account: _khadim,
        bookings: _GalleryBookings('K07'),
      );
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(t.view.resetViewInsets);
      final name = find.byType(TextFormField).first,
          phone = find.byKey(const ValueKey('visitor-phone'));
      await t.ensureVisible(name);
      await t.enterText(name, 'Amina M.');
      await t.ensureVisible(phone);
      await t.enterText(phone, '+919999900001');
      await t.pumpAndSettle();
      expect(find.text('Amina M.'), findsOneWidget);
      expect(
        t.getRect(phone).bottom,
        lessThanOrEqualTo(t.view.physicalSize.height - 300 + 2),
      );
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('PDF pass and history exports', (t) async {
    await t.runAsync(() async {
      final pass = await PassDownload.bytes(_booking('confirmed')),
          history = await visitorHistoryPdf('+919999900001', _history);
      for (final f in {'V25': pass, 'A06': history}.entries) {
        expect(String.fromCharCodes(f.value.take(4)), '%PDF');
        if (const bool.fromEnvironment('CAPTURE_QA')) {
          await Directory('build/qa').create(recursive: true);
          await File('build/qa/panel_${f.key}.pdf').writeAsBytes(f.value);
        }
      }
    });
  });
}
