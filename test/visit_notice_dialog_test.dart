import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/app.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/features/authentication/domain/auth_repository.dart';
import 'package:keekot_thangal/features/booking/domain/booking_models.dart';
import 'package:keekot_thangal/features/booking/presentation/booking_page.dart';
import 'package:keekot_thangal/features/booking/presentation/visit_notice_dialog.dart';
import 'package:keekot_thangal/features/home/presentation/home_booking_sheet.dart';

import 'fixtures.dart';
import 'home_notice_test.dart' show NoticeBookings, noticeFor;
import 'navigation_helpers.dart';
import 'quick_booking_test.dart' show HomeBookings;
import 'widget_test.dart' show captureKey, capturePage;

class TrackedBookings extends HomeBookings {
  int holds = 0, confirmations = 0;
  @override
  Future<SlotHold> createHold(
    VisitSlot slot,
    int visitors,
    String requestId, {
    String? bookingToken,
  }) {
    holds++;
    return super.createHold(
      slot,
      visitors,
      requestId,
      bookingToken: bookingToken,
    );
  }

  @override
  Future<String> confirm(
    String holdId,
    String name,
    String address, {
    String? visitorPhone,
    String? bookingToken,
  }) {
    confirmations++;
    return super.confirm(
      holdId,
      name,
      address,
      visitorPhone: visitorPhone,
      bookingToken: bookingToken,
    );
  }
}

void main() {
  setUpAll(() async {
    for (final font
        in {
          'Playfair Display': 'PlayfairDisplay.ttf',
          'Plus Jakarta Sans': 'PlusJakartaSans.ttf',
          'Noto Sans Malayalam': 'NotoSansMalayalam.ttf',
        }.entries) {
      await (FontLoader(font.key)
        ..addFont(rootBundle.load('assets/fonts/${font.value}'))).load();
    }
    await (FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  Future<ProviderContainer> mount(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    String language = 'en',
    double scale = 1,
    TrackedBookings? bookings,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(FakeAuth()),
            bookingRepositoryProvider.overrideWithValue(
              bookings ?? TrackedBookings(),
            ),
          ],
          child: const KeekotApp(),
        ),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(KeekotApp)),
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
    expect(find.byType(VisitNoticeDialog), findsOneWidget);
  }

  FilledButton continueButton(WidgetTester tester) =>
      tester.widget(find.byKey(const ValueKey('visit-notice-continue')));

  for (final language in ['en', 'ml']) {
    for (final desktop in [false, true]) {
      testWidgets(
        '$language notice on ${desktop ? 'desktop' : 'mobile'} gates booking',
        (tester) async {
          final bookings = TrackedBookings();
          final container = await mount(
            tester,
            language: language,
            size: desktop ? const Size(1440, 1000) : const Size(390, 844),
            bookings: bookings,
          );
          final draft = container.read(draftProvider);
          await open(tester);
          expect(continueButton(tester).onPressed, isNull);
          final title = desktop ? 'Important visit notice' : 'Visit notice';
          final text = language == 'ml' ? translateMalayalam(title) : title;
          final notice = find.byType(VisitNoticeDialog);
          expect(
            find.descendant(of: notice, matching: find.text(text)),
            findsOneWidget,
          );
          final sheet = find.ancestor(
            of: notice,
            matching: find.byType(BottomSheet),
          );
          expect(sheet, desktop ? findsNothing : findsOneWidget);
          if (!desktop) {
            final surface = tester.getRect(sheet);
            expect(surface.left, 0);
            expect(surface.right, tester.view.physicalSize.width);
            expect(surface.bottom, tester.view.physicalSize.height);
          }
          expect(find.byType(HomeBookingSheet), findsNothing);
          expect(find.byType(BookingPage), findsNothing);
          expect(bookings.holds, 0);
          expect(bookings.confirmations, 0);
          expect(container.read(draftProvider), same(draft));
          await capturePage(
            tester,
            'visit_notice_${desktop ? 'desktop' : 'mobile'}_$language',
          );
          await acknowledgeVisitNotice(tester);
          expect(find.byType(VisitNoticeDialog), findsNothing);
          expect(
            find.byType(desktop ? BookingPage : HomeBookingSheet),
            findsOneWidget,
          );
          // Acknowledgement itself never books or reserves a slot.
          expect(bookings.holds, 0);
          expect(bookings.confirmations, 0);
          expect(tester.takeException(), isNull);
        },
      );
    }
    testWidgets(
      '$language large text on a small phone can scroll and continue',
      (tester) async {
        await mount(
          tester,
          language: language,
          size: const Size(320, 568),
          scale: 2,
        );
        await open(tester);
        expect(tester.takeException(), isNull);
        await acknowledgeVisitNotice(tester);
        expect(find.byType(HomeBookingSheet), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final action in ['cancel', 'close', 'escape', 'back', 'home', 'swipe']) {
    testWidgets(
      '$action dismisses without mutation and next attempt is unchecked',
      (tester) async {
        final bookings = TrackedBookings();
        final container = await mount(tester, bookings: bookings);
        final draft = container.read(draftProvider);
        await open(tester);
        final checkbox = find.byKey(const ValueKey('visit-notice-acknowledge'));
        await tester.ensureVisible(checkbox);
        await tester.tap(checkbox);
        await tester.pumpAndSettle();
        switch (action) {
          case 'escape':
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          case 'back':
            await tester.binding.handlePopRoute();
          case 'swipe':
            final handle =
                tester.getRect(find.byType(BottomSheet)).topCenter +
                const Offset(0, 18);
            await tester.flingFrom(handle, const Offset(0, 400), 1400);
          case 'home':
            await tester.tap(
              find.byKey(const ValueKey('bottom-navigation-/')).hitTestable(),
            );
          default:
            await tester.tap(find.byKey(ValueKey('visit-notice-$action')));
        }
        await tester.pumpAndSettle();
        expect(find.byType(VisitNoticeDialog), findsNothing);
        expect(find.byType(HomeBookingSheet), findsNothing);
        expect(
          container
              .read(routerProvider)
              .routeInformationProvider
              .value
              .uri
              .path,
          '/',
        );
        expect(container.read(draftProvider), same(draft));
        expect(bookings.holds, 0);
        expect(bookings.confirmations, 0);
        await open(tester);
        expect(continueButton(tester).onPressed, isNull);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final entry in [
    'header',
    'hero',
    'footer',
    'drawer',
    'tablet',
    'my-bookings',
    'mobile-away',
  ]) {
    testWidgets('$entry visitor entry opens the shared notice', (tester) async {
      final mobile = ['drawer', 'mobile-away'].contains(entry);
      final container = await mount(
        tester,
        size: Size(
          mobile
              ? 390
              : entry == 'tablet'
              ? 900
              : 1440,
          1000,
        ),
      );
      final router = container.read(routerProvider);
      Finder button;
      if (entry == 'my-bookings') {
        router.go('/my-bookings');
        await tester.pumpAndSettle();
        button = find.text('Book a visit');
      } else if (entry == 'mobile-away') {
        router.go('/information');
        await tester.pumpAndSettle();
        button = find.byKey(const ValueKey('bottom-navigation-/book'));
      } else if (entry == 'drawer') {
        await tester.tap(find.byKey(const ValueKey('header-menu')));
        await tester.pumpAndSettle();
        button = find.widgetWithText(ListTile, 'Book a visit');
      } else {
        button =
            find.text(switch (entry) {
              'header' => 'Book Visit',
              'hero' => 'Book a visit',
              'footer' => 'Plan my visit',
              _ => 'Book',
            }).first;
      }
      final previous = router.routeInformationProvider.value.uri;
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(VisitNoticeDialog), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('visit-notice-cancel')));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri, previous);
      expect(find.byType(HomeBookingSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('returning from confirmation keeps the current booking attempt', (
    tester,
  ) async {
    final container = await mount(tester, size: const Size(1440, 1000));
    await open(tester);
    await acknowledgeVisitNotice(tester);
    final router = container.read(routerProvider);
    router.go('/book/confirmation');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book Visit').first);
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/book');
    expect(find.byType(VisitNoticeDialog), findsNothing);
    expect(find.byType(BookingPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('language updates in place and preserves acknowledgement', (
    tester,
  ) async {
    await mount(tester);
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('visit-notice-acknowledge')));
    await tester.pumpAndSettle();
    AppLanguage.select(tester.element(find.byType(VisitNoticeDialog)), 'ml');
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(VisitNoticeDialog),
        matching: find.text('സന്ദർശന സമയം തിരഞ്ഞെടുക്കുക'),
      ),
      findsOneWidget,
    );
    expect(
      find.text('ഞാൻ ഫോണിലൂടെ മുൻകൂട്ടി ബുക്ക് ചെയ്തിട്ടുണ്ട്.'),
      findsOneWidget,
    );
    expect(continueButton(tester).onPressed, isNotNull);
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('visit-notice-acknowledge')),
          )
          .value,
      isTrue,
    );
    AppLanguage.select(tester.element(find.byType(VisitNoticeDialog)), 'en');
    await tester.pumpAndSettle();
    expect(find.text('Select visit time'), findsOneWidget);
    expect(continueButton(tester).onPressed, isNotNull);
    await capturePage(tester, 'visit_notice_mobile_en_confirmed');
    await tester.tap(find.byKey(const ValueKey('visit-notice-acknowledge')));
    await tester.pumpAndSettle();
    expect(continueButton(tester).onPressed, isNull);
  });

  testWidgets(
    'rapid launcher and continue presses open only one booking sheet',
    (tester) async {
      await mount(tester);
      final button = find.byKey(const ValueKey('home-hero-booking'));
      final launcher = tester.widget<FilledButton>(button).onPressed!;
      launcher();
      launcher();
      await tester.pumpAndSettle();
      expect(find.byType(VisitNoticeDialog), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('visit-notice-acknowledge')));
      await tester.pumpAndSettle();
      final proceed = continueButton(tester).onPressed!;
      proceed();
      proceed();
      await tester.pumpAndSettle();
      expect(find.byType(HomeBookingSheet), findsNothing);
      await enterBookingPasscode(tester);
      expect(find.byType(HomeBookingSheet), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(HomeBookingSheet), findsNothing);
      expect(find.byType(VisitNoticeDialog), findsNothing);
      await open(tester);
      expect(continueButton(tester).onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'active admin announcement updates live using the existing source',
    (tester) async {
      final bookings =
          NoticeBookings()
            ..notice = noticeFor('Please arrive 15 minutes before your visit.');
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuth()),
          bookingRepositoryProvider.overrideWithValue(bookings),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const LanguageRoot(
            child: MaterialApp(home: Scaffold(body: VisitNoticeDialog())),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Please arrive 15 minutes before your visit.'),
        findsOneWidget,
      );
      bookings.setNotice(noticeFor('Updated visitor instructions'));
      await tester.pumpAndSettle();
      expect(find.text('Updated visitor instructions'), findsOneWidget);
      expect(
        find.text('Please arrive 15 minutes before your visit.'),
        findsNothing,
      );
      bookings.setNotice(null);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('visit-notice-announcement')),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await bookings.changes.close();
    },
  );

  for (final staff in [
    const AppUser('admin', '+919999999999', admin: true),
    const AppUser(
      'khadim',
      '+919999999999',
      khadim: true,
      permissions: ['bookings'],
    ),
  ]) {
    testWidgets(
      '${staff.id} retains the existing booking action without visitor acknowledgement',
      (tester) async {
        var opened = 0;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(FakeAuth(user: staff)),
            ],
            child: MaterialApp(
              home: Builder(
                builder:
                    (context) => Scaffold(
                      body: FilledButton(
                        onPressed:
                            () => runVisitorBookingEntry(context, () {
                              opened++;
                            }),
                        child: const Text('Book'),
                      ),
                    ),
              ),
            ),
          ),
        );
        // Resolve the same auth stream used by the application.
        final context = tester.element(find.byType(FilledButton));
        ProviderScope.containerOf(context).listen(authProvider, (_, _) {});
        await tester.pumpAndSettle();
        await tester.tap(find.text('Book'));
        await tester.pumpAndSettle();
        expect(opened, 1);
        expect(find.byType(VisitNoticeDialog), findsNothing);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('keyboard focus returns to the triggering button on cancel', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuth()),
          bookingRepositoryProvider.overrideWithValue(FakeBookings()),
        ],
        child: LanguageRoot(
          child: MaterialApp(
            theme: buildTheme(),
            home: Builder(
              builder:
                  (context) => Scaffold(
                    body: FilledButton(
                      focusNode: focus,
                      onPressed: () => runVisitorBookingEntry(context, () {}),
                      child: const Text('Book'),
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(VisitNoticeDialog), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
