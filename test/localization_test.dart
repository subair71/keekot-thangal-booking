import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keekot_thangal/app/app.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/features/booking/presentation/booking_page.dart';
import 'package:keekot_thangal/features/home/presentation/home_booking_sheet.dart';
import 'package:keekot_thangal/features/home/presentation/quick_booking_card.dart';

import 'fixtures.dart';
import 'navigation_helpers.dart';

void main() {
  setUpAll(() async {
    for (final font in {
      'Playfair Display': 'PlayfairDisplay.ttf',
      'Plus Jakarta Sans': 'PlusJakartaSans.ttf',
      'Noto Sans Malayalam': 'NotoSansMalayalam.ttf',
    }.entries) {
      final loader = FontLoader(font.key)
        ..addFont(rootBundle.load('assets/fonts/${font.value}'));
      await loader.load();
    }
  });

  setUpAll(() async {
    final font = FontLoader('Noto Sans Malayalam')
      ..addFont(rootBundle.load('assets/fonts/NotoSansMalayalam.ttf'));
    await font.load();
  });
  test('Malayalam formats counts and dates without altering identifiers', () {
    expect(
      translateMalayalam('12 available time slots'),
      '12 സമയങ്ങൾ ലഭ്യമാണ്',
    );
    expect(translateMalayalam('Mon, 12 Oct 2026'), 'തിങ്കൾ, 12 ഒക്ടോബർ 2026');
    expect(translateMalayalam('2026-10-12'), '2026-10-12');
    expect(
      translateMalayalam('KT-20300110-012345ABCDEF'),
      'KT-20300110-012345ABCDEF',
    );
  });
  for (final (width, scale) in [(320.0, 2.0), (393.0, 1.0), (1440.0, 1.0)]) {
    testWidgets('Home app bar switches language at $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(FakeAuth()),
            bookingRepositoryProvider.overrideWithValue(FakeBookings()),
          ],
          child: const KeekotApp(),
        ),
      );
      await tester.pumpAndSettle();
      final button = find
          .byKey(const ValueKey('home-language-button'))
          .hitTestable();
      for (final (label, locale) in [('മലയാളം', 'ml'), ('English', 'en')]) {
        if (width >= 768) {
          expect(
            find.descendant(of: button, matching: find.text(label)),
            findsOneWidget,
          );
        }
        expect(tester.getSize(button).shortestSide, greaterThanOrEqualTo(48));
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(Localizations.localeOf(tester.element(button)), Locale(locale));
        expect(find.byType(Drawer), findsNothing);
        expect(tester.takeException(), isNull);
        if (width < 768 && locale == 'ml') {
          final scroll = find.byKey(
            const PageStorageKey('sanctuary-mobile-scroll'),
          );
          await tester.drag(scroll, const Offset(0, -500));
          await tester.pumpAndSettle();
          expect(button.hitTestable(), findsOneWidget);
        }
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
  for (final width in [375.0, 768.0, 1440.0]) {
    testWidgets('language toggle and booking state at $width', (tester) async {
      tester.view.physicalSize = Size(width, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(FakeAuth()),
            bookingRepositoryProvider.overrideWithValue(FakeBookings()),
          ],
          child: const KeekotApp(),
        ),
      );
      await tester.pumpAndSettle();
      final menu = find.byKey(const ValueKey('header-menu'));
      await selectDrawerLanguage(tester, 'ml');
      await tester.pumpAndSettle();
      expect(
        find.text(
          width < 768
              ? translateMalayalam(
                  'Plan your visit to Sayyid Ali Noufal Thangal',
                )
              : 'ശാന്തമായ ഒരിടം.\nഹൃദയപൂർവമായ സന്ദർശനം.',
        ),
        findsOneWidget,
      );
      expect(Localizations.localeOf(tester.element(menu)), const Locale('ml'));
      expect(tester.takeException(), isNull);
      final booking = width < 768
          ? find.byKey(const ValueKey('bottom-navigation-/book'))
          : find.text('സന്ദർശനം ബുക്ക് ചെയ്യുക').first;
      await tester.ensureVisible(booking);
      await tester.tap(booking);
      await tester.pumpAndSettle();
      await acknowledgeVisitNotice(tester);
      final mobile = width < 768;
      final bookingView = find.byType(mobile ? HomeBookingSheet : BookingPage);
      final bookingForm = find.byType(mobile ? QuickBookingCard : BookingPage);
      final title = mobile ? 'Choose your visit' : 'Select your visit';
      expect(bookingView, findsOneWidget);
      expect(
        find.descendant(
          of: bookingView,
          matching: find.text(translateMalayalam(title)),
        ),
        findsOneWidget,
      );
      final state = tester.state(bookingForm);
      final add = find.byTooltip('ഒരു സന്ദർശകനെ കൂട്ടുക');
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      final remove = find.widgetWithIcon(IconButton, Icons.remove);
      expect(tester.widget<IconButton>(remove).onPressed, isNotNull);
      if (mobile) {
        AppLanguage.select(tester.element(bookingView), 'en');
      } else {
        await tester.tap(find.byKey(const ValueKey('home-language-button')));
      }
      await tester.pumpAndSettle();
      expect(tester.state(bookingForm), same(state));
      expect(
        find.descendant(of: bookingView, matching: find.text(title)),
        findsOneWidget,
      );
      expect(
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.remove))
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
      if (mobile) {
        await tester.tap(find.byKey(const ValueKey('home-booking-close')));
        await tester.pumpAndSettle();
      }
      GoRouter.of(tester.element(menu)).go('/information');
      await tester.pumpAndSettle();
      // Header shortcuts must work from a different page and within Home.
      for (final item in [
        ('Videos', width < 768 ? '/videos' : '/?section=videos'),
        ('Visitor guide', width < 768 ? '/information' : '/?section=guide'),
        (width < 768 ? 'Frequently asked questions' : 'FAQ', '/faq'),
      ]) {
        // The Home header scrolls with the photograph.
        await tester.ensureVisible(menu);
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, item.$1));
        await tester.pumpAndSettle();
        final uri = GoRouter.of(
          tester.element(menu),
        ).routeInformationProvider.value.uri;
        expect(uri.toString(), item.$2);
        expect(find.byType(Drawer), findsNothing);
        expect(tester.takeException(), isNull);
      }
      final reserve = find.text('How do I reserve a visit?');
      await tester.ensureVisible(reserve);
      await tester.tap(reserve);
      await tester.pumpAndSettle();
      expect(find.textContaining('follow the steps to verify'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
