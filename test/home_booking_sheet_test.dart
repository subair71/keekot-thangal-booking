import 'navigation_helpers.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/app.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/core/config/app_config.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/features/booking/presentation/booking_page.dart';
import 'package:keekot_thangal/features/booking/presentation/confirmation_page.dart';
import 'package:keekot_thangal/features/home/presentation/home_booking_sheet.dart';
import 'package:keekot_thangal/features/home/presentation/mobile_quick_booking.dart';
import 'package:keekot_thangal/features/home/presentation/quick_booking_card.dart';

import 'fixtures.dart';
import 'mobile_quick_booking_layout_test.dart' show IrregularMobileBookings;
import 'quick_booking_test.dart' show HomeBookings;
import 'widget_test.dart' show captureKey, capturePage;

class _BookingSheetConfig extends AppConfig {
  @override
  String get environment => 'production';
}

Future<void> confirmationStepLoaded() => loadConfirmationStep();

void main() {
  setUpAll(() async {
    for (final entry in {
      'Plus Jakarta Sans': 'assets/fonts/PlusJakartaSans.ttf',
      'Noto Sans Malayalam': 'assets/fonts/NotoSansMalayalam.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(
        entry.key,
      )..addFont(rootBundle.load(entry.value))).load();
    }
  });

  Future<ProviderContainer> mount(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double scale = 1,
    String language = 'en',
    FakeBookings? bookings,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(_BookingSheetConfig()),
        authRepositoryProvider.overrideWithValue(FakeAuth()),
        bookingRepositoryProvider.overrideWithValue(bookings ?? HomeBookings()),
      ],
    );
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
    AppLanguage.select(tester.element(find.byType(Scaffold).first), language);
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> open(WidgetTester tester) async {
    final button = find.byKey(const ValueKey('home-hero-booking'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    await acknowledgeVisitNotice(tester);
  }

  Future<void> finish(WidgetTester tester, ProviderContainer container) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump();
  }

  for (final size in [
    const Size(390, 844),
    const Size(768, 900),
    const Size(1280, 900),
  ]) {
    testWidgets('home booking uses the correct layout at ${size.width}', (
      tester,
    ) async {
      final container = await mount(tester, size: size);
      final router = container.read(routerProvider);
      if (size.width >= 768) {
        expect(find.byType(QuickBookingCard), findsNothing);
        expect(find.byType(HomeBookingLauncher), findsOneWidget);
        router.go('/?section=book');
        await tester.pumpAndSettle();
        expect(find.byType(QuickBookingCard), findsNothing);
        await capturePage(
          tester,
          'home_booking_launcher_${size.width.toInt()}',
        );
        final book = find.text('Book a visit').first;
        await tester.ensureVisible(book);
        await tester.tap(book);
        await tester.pumpAndSettle();
        await acknowledgeVisitNotice(tester);
        expect(find.byType(BookingPage), findsOneWidget);
        expect(find.byType(HomeBookingSheet), findsNothing);
        expect(router.routeInformationProvider.value.uri.path, '/book');
        expect(tester.takeException(), isNull);
        await finish(tester, container);
        return;
      }
      expect(find.byType(QuickBookingCard), findsNothing);
      final draft = container.read(draftProvider);
      await open(tester);
      expect(find.byType(HomeBookingSheet), findsOneWidget);
      expect(find.byType(QuickBookingCard), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/');
      expect(find.text('10:00 AM'), findsOneWidget);
      expect(find.text('10:30 AM'), findsNothing);
      await capturePage(tester, 'home_booking_sheet_${size.width.toInt()}');
      await tester.tap(find.byKey(const ValueKey('home-booking-close')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeBookingSheet), findsNothing);
      expect(router.routeInformationProvider.value.uri.path, '/');
      expect(container.read(draftProvider), same(draft));
      expect(tester.takeException(), isNull);
      await finish(tester, container);
    });
  }

  testWidgets('bottom booking button opens sheet and back returns home', (
    tester,
  ) async {
    final container = await mount(tester);
    await tester.tap(find.byKey(const ValueKey('bottom-navigation-/book')));
    await tester.pumpAndSettle();
    await acknowledgeVisitNotice(tester);
    expect(find.byType(HomeBookingSheet), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeBookingSheet), findsNothing);
    expect(
      container.read(routerProvider).routeInformationProvider.value.uri.path,
      '/',
    );
    expect(tester.takeException(), isNull);
    await finish(tester, container);
  });

  testWidgets('mobile selection survives dismissing and reopening the sheet', (
    tester,
  ) async {
    final container = await mount(tester);
    await open(tester);
    final slot = find.descendant(
      of: find.byType(MobileQuickBooking),
      matching: find.text('10:00 AM'),
    );
    await tester.ensureVisible(slot);
    await tester.tap(slot);
    await tester.pumpAndSettle();
    final selected = container.read(mobileVisitSelectionProvider);
    await tester.tap(find.byKey(const ValueKey('home-booking-close')));
    await tester.pumpAndSettle();
    await open(tester);
    expect(container.read(mobileVisitSelectionProvider), same(selected));
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('quick-continue')))
          .onPressed,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
    await finish(tester, container);
  });

  testWidgets('large Malayalam keeps booking controls reachable by scrolling', (
    tester,
  ) async {
    final container = await mount(
      tester,
      size: const Size(375, 667),
      scale: 1.8,
      language: 'ml',
      bookings: IrregularMobileBookings(),
    );
    await open(tester);
    expect(find.byTooltip(translateMalayalam('Select date')), findsOneWidget);
    final proceed = find.byKey(const ValueKey('quick-continue'));
    final footer = find.byKey(const ValueKey('mobile-booking-footer'));
    await tester.ensureVisible(proceed);
    await tester.pumpAndSettle();
    expect(proceed.hitTestable(), findsOneWidget);
    expect(footer, findsOneWidget);
    expect(tester.getRect(footer).bottom, lessThanOrEqualTo(667));
    expect(tester.getRect(footer).top, greaterThan(0));
    await tester.ensureVisible(
      find.byTooltip(translateMalayalam('Add one visitor')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byTooltip(translateMalayalam('Add one visitor')).hitTestable(),
      findsOneWidget,
    );
    final slots = IrregularMobileBookings().slotsFor(testConfig.dates().first);
    Rect slotRect(int index) =>
        tester.getRect(find.byKey(ValueKey('mobile-slot-${slots[index].id}')));
    expect(slotRect(1).top, greaterThanOrEqualTo(slotRect(0).bottom));
    expect(slotRect(2).top, greaterThanOrEqualTo(slotRect(1).bottom));
    expect(tester.takeException(), isNull);
    await capturePage(tester, 'booking_sheet_demo_ml_375x667_large');
    await finish(tester, container);
  });

  testWidgets(
    'iOS booking shows the full-height sheet and persistent navigation',
    (tester) async {
      final container = await mount(tester);
      await open(tester);
      final close = find.byKey(const ValueKey('home-booking-close'));
      expect(
        ModalRoute.of(tester.element(close)),
        isA<ModalBottomSheetRoute<String>>(),
      );
      expect(close.hitTestable(), findsOneWidget);
      expect(
        find.byKey(const ValueKey('quick-continue')).hitTestable(),
        findsOneWidget,
      );
      expect(
        tester
            .getRect(find.byKey(const ValueKey('mobile-booking-footer')))
            .bottom,
        lessThanOrEqualTo(844),
      );
      expect(tester.takeException(), isNull);
      await capturePage(tester, 'booking_sheet_demo_ios_390x844');
      await finish(tester, container);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('short enlarged viewport keeps all booking controls reachable', (
    tester,
  ) async {
    final container = await mount(
      tester,
      size: const Size(393, 420),
      scale: 1.8,
      language: 'ml',
    );
    try {
      await open(tester);
      expect(tester.takeException(), isNull);
      final proceed = find.byKey(const ValueKey('quick-continue'));
      await tester.ensureVisible(proceed);
      await tester.pumpAndSettle();
      expect(proceed.hitTestable(), findsOneWidget);
      await capturePage(tester, 'booking_sheet_demo_ml_short_393x420');
      final add = find.byTooltip(translateMalayalam('Add one visitor'));
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      expect(add.hitTestable(), findsOneWidget);
      final date = find.byKey(const ValueKey('quick-date'));
      await tester.ensureVisible(date);
      await tester.pumpAndSettle();
      expect(date.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await finish(tester, container);
    }
  });

  testWidgets('signed-in visitor confirms the visit inside the bottom sheet', (
    tester,
  ) async {
    final container = await mount(tester);
    await open(tester);
    final slot = find.descendant(
      of: find.byType(MobileQuickBooking),
      matching: find.text('10:00 AM'),
    );
    await tester.ensureVisible(slot);
    await tester.tap(slot);
    await tester.pumpAndSettle();
    final proceed = find.byKey(const ValueKey('quick-continue'));
    await tester.ensureVisible(proceed);
    await tester.tap(proceed);
    // The hold countdown ticks every second, so the sheet never settles.
    await tester.runAsync(confirmationStepLoaded);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    final confirm = find.byType(ConfirmationPage);
    expect(confirm, findsOneWidget);
    expect(
      ModalRoute.of(tester.element(confirm)),
      isA<ModalBottomSheetRoute<String>>(),
    );
    expect(
      container.read(routerProvider).routeInformationProvider.value.uri.path,
      '/',
    );
    expect(find.text('STEP 2 OF 2'), findsOneWidget);
    final change = find.text('Change date or time');
    tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position
        .jumpTo(10000);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(change);
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmationPage), findsNothing);
    expect(find.byType(MobileQuickBooking), findsOneWidget);
    expect(tester.takeException(), isNull);
    await finish(tester, container);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('home booking section link opens the same sheet', (tester) async {
    final container = await mount(tester);
    container.read(routerProvider).go('/?section=book');
    await tester.pumpAndSettle();
    await acknowledgeVisitNotice(tester);
    expect(find.byType(HomeBookingSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
    await finish(tester, container);
  });
}
