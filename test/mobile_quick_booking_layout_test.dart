import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:keekot_thangal/app/app.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/core/config/app_config.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/core/utils/visit_clock.dart';
import 'package:keekot_thangal/features/booking/domain/booking_models.dart';
import 'package:keekot_thangal/features/home/presentation/mobile_quick_booking.dart';

import 'fixtures.dart';
import 'navigation_helpers.dart';
import 'widget_test.dart' show captureKey, capturePage;

class _ProductionLayout extends AppConfig {
  @override
  String get environment => 'production';
}

class IrregularMobileBookings extends FakeBookings {
  // These are server-provided starts, deliberately unrelated to the configured
  // 30-minute interval. The UI must preserve them rather than fill in a grid.
  static const times = [
    '07:05',
    '07:17',
    '07:42',
    '08:03',
    '08:19',
    '08:41',
    '09:02',
    '09:16',
    '09:43',
    '10:01',
    '10:14',
    '10:37',
    '11:02',
    '11:18',
    '11:41',
    '12:04',
    '12:19',
    '12:43',
    '13:07',
    '13:22',
    '13:47',
    '14:01',
    '14:16',
    '14:39',
    '15:03',
    '15:17',
    '15:38',
    '16:06',
    '16:21',
    '16:44',
    '17:03',
    '17:18',
    '17:41',
    '18:02',
    '18:16',
    '18:39',
  ];

  List<VisitSlot> slotsFor(String day) => [
    for (var i = 0; i < times.length; i++)
      VisitSlot(
        id: 'server-$day-$i',
        visitDate: day,
        startTime: times[i],
        endTime: _endTime(times[i]),
        startAt: VisitClock.epoch(day, times[i]),
        endAt: VisitClock.epoch(day, _endTime(times[i])),
        remaining: i == 0 ? 2 : 6,
        capacity: 6,
        status: SlotStatus.available,
      ),
  ];

  static String _endTime(String start) {
    final parts = start.split(':').map(int.parse).toList();
    final minutes = parts[0] * 60 + parts[1] + 8;
    return '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
        '${(minutes % 60).toString().padLeft(2, '0')}';
  }

  @override
  Stream<Set<String>> watchClosedDays() =>
      Stream.value({testConfig.dates()[2]});

  @override
  Future<Availability> availability(String day) async =>
      Availability(slotsFor(day), DateTime.now().millisecondsSinceEpoch);
}

void main() {
  setUpAll(() async {
    for (final entry in {
      'Playfair Display': 'assets/fonts/PlayfairDisplay.ttf',
      'Plus Jakarta Sans': 'assets/fonts/PlusJakartaSans.ttf',
      'Noto Sans Malayalam': 'assets/fonts/NotoSansMalayalam.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(
        entry.key,
      )..addFont(rootBundle.load(entry.value))).load();
    }
  });

  Future<({ProviderContainer container, Future<void> Function() finish})> open(
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 660);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(_ProductionLayout()),
        authRepositoryProvider.overrideWithValue(FakeAuth()),
        bookingRepositoryProvider.overrideWithValue(IrregularMobileBookings()),
      ],
    );
    var finished = false;
    Future<void> finish() async {
      if (finished) return;
      finished = true;
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.pump();
    }

    addTearDown(finish);
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: UncontrolledProviderScope(
          container: container,
          child: const KeekotApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    AppLanguage.select(tester.element(find.byType(Scaffold).first), 'en');
    await tester.pumpAndSettle();
    final launch = find.byKey(const ValueKey('home-hero-booking'));
    await tester.ensureVisible(launch);
    await tester.pumpAndSettle();
    await tester.tap(launch);
    await tester.pumpAndSettle();
    await acknowledgeVisitNotice(tester);
    return (container: container, finish: finish);
  }

  Finder slot(VisitSlot value) =>
      find.byKey(ValueKey('mobile-slot-${value.id}'));

  testWidgets(
    'irregular times fill the sheet while booking controls stay fixed',
    (tester) async {
      final harness = await open(tester);
      try {
        final day = testConfig.dates().first;
        final expected = IrregularMobileBookings().slotsFor(day);
        final grid = find.byKey(ValueKey('mobile-slots-$day'));
        final footer = find.byKey(const ValueKey('mobile-booking-footer'));
        final date = find.byKey(const ValueKey('quick-date'));
        final gridRect = tester.getRect(grid);
        final platform = Theme.of(tester.element(grid)).platform;
        await capturePage(
          tester,
          'booking_sheet_demo_en_${platform.name}_393x660',
        );
        final visible = expected.where((value) {
          final candidate = slot(value);
          if (candidate.evaluate().isEmpty) return false;
          final rect = tester.getRect(candidate);
          return rect.top >= gridRect.top && rect.bottom <= gridRect.bottom;
        }).toList();
        expect(
          visible.length,
          equals(6),
          reason:
              '${platform.name}: ${visible.length} fully visible slots in $gridRect',
        );
        final firstRow = expected
            .take(3)
            .map((value) => tester.getRect(slot(value)));
        expect(firstRow.map((rect) => rect.top).toSet(), hasLength(1));
        for (final rect in firstRow) {
          expect(rect.height, greaterThanOrEqualTo(48));
        }
        expect(
          tester.getRect(slot(expected[3])).top,
          greaterThan(tester.getRect(slot(expected.first)).top),
        );
        for (final value in visible) {
          expect(
            find.descendant(
              of: slot(value),
              matching: find.text(VisitClock.timeLabel(value.startTime)),
            ),
            findsOneWidget,
          );
        }
        expect(find.text('7:00 AM'), findsNothing);
        expect(find.text('Open'), findsNothing);
        expect(find.text('Reserve a Visit Slot'), findsNothing);

        final footerBefore = tester.getRect(footer);
        final dateBefore = tester.getRect(date);
        expect(footerBefore.bottom, lessThanOrEqualTo(660));
        final proceed = find.byKey(const ValueKey('quick-continue'));
        expect(proceed.hitTestable(), findsOneWidget);
        expect(
          tester.getRect(find.byTooltip('Add one visitor')).right,
          lessThanOrEqualTo(tester.getRect(proceed).left),
        );
        await tester.tap(slot(expected.first));
        await tester.pumpAndSettle();
        await capturePage(
          tester,
          'booking_sheet_demo_selected_${platform.name}_393x660',
        );
        await tester.drag(grid, const Offset(0, -300));
        await tester.pumpAndSettle();
        final scroll = tester.state<ScrollableState>(
          find.descendant(of: grid, matching: find.byType(Scrollable)).first,
        );
        expect(
          scroll.position.pixels,
          inInclusiveRange(0, scroll.position.maxScrollExtent),
        );
        expect(find.text('View all availability'), findsOneWidget);
        expect(tester.getRect(footer), footerBefore);
        expect(tester.getRect(date), dateBefore);
        expect(tester.takeException(), isNull);
      } finally {
        await harness.finish();
      }
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('capacity and date changes invalidate a selected server slot', (
    tester,
  ) async {
    final harness = await open(tester);
    final container = harness.container;
    try {
      final day = testConfig.dates().first;
      final first = IrregularMobileBookings().slotsFor(day).first;
      final proceed = find.byKey(const ValueKey('quick-continue'));
      expect(container.read(mobileVisitSelectionProvider).visitors, 2);
      await tester.tap(slot(first));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(proceed).onPressed, isNotNull);
      final platform = Theme.of(tester.element(proceed)).platform;
      await capturePage(
        tester,
        'booking_sheet_demo_selected_${platform.name}_393x660',
      );
      await tester.tap(find.byTooltip('Add one visitor'));
      await tester.pumpAndSettle();
      expect(container.read(mobileVisitSelectionProvider).visitors, 3);
      expect(tester.widget<FilledButton>(proceed).onPressed, isNull);
      expect(
        find.text(
          'Your selected time is no longer available for this group. Choose another time.',
        ),
        findsOneWidget,
      );

      // A different available slot can accept the enlarged group.
      final second = IrregularMobileBookings().slotsFor(day)[1];
      await tester.tap(slot(second));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(proceed).onPressed, isNotNull);
      await tester.tap(find.byKey(const ValueKey('quick-date')));
      await tester.pumpAndSettle();
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      final nextDay = testConfig.dates()[1];
      expect(picker.selectableDayPredicate!(DateTime.parse(nextDay)), isTrue);
      expect(
        picker.selectableDayPredicate!(DateTime.parse(testConfig.dates()[2])),
        isFalse,
      );
      await tester.tap(find.byTooltip('Switch to input'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        DateFormat.yMd('en').format(DateTime.parse(nextDay)),
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      final state = container.read(mobileVisitSelectionProvider);
      expect(state.date, nextDay);
      expect(state.slotId, isNull);
      expect(state.visitors, 3);
      expect(tester.widget<FilledButton>(proceed).onPressed, isNull);
      expect(find.byKey(ValueKey('mobile-slots-$nextDay')), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await harness.finish();
    }
  });
}
