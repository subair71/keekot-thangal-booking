import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/app.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/core/widgets/sanctuary_mobile_shell.dart';
import 'package:keekot_thangal/features/nikah/application/nikah_launch.dart';
import 'package:keekot_thangal/features/nikah/presentation/nikah_home_card.dart';
import 'package:keekot_thangal/features/nikah/presentation/nikah_pages.dart';
import 'package:keekot_thangal/features/nikah/application/nikah_providers.dart';
import 'package:keekot_thangal/features/nikah/presentation/nikah_coming_soon.dart';

import 'fixtures.dart';
import 'nikah_test.dart' show FakeNikah;
import 'widget_test.dart' show captureKey, capturePage;

void main() {
  setUpAll(() async {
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

  Future<ProviderContainer> mount(
    WidgetTester tester,
    FakeNikah repo, {
    double width = 390,
    bool signedIn = false,
    bool launched = false,
    double bottomInset = 0,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(bottom: bottomInset);
    tester.view.viewPadding = FakeViewPadding(bottom: bottomInset);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: ProviderScope(
          overrides: [
            nikahLaunchedProvider.overrideWithValue(launched),
            authRepositoryProvider.overrideWithValue(
              signedIn ? FakeAuth() : FakeAuth(user: null),
            ),
            bookingRepositoryProvider.overrideWithValue(FakeBookings()),
            nikahRepositoryProvider.overrideWithValue(repo),
          ],
          child: const KeekotApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(KeekotApp)));
  }

  void expectNikahSelected(WidgetTester tester) {
    final tab = find.byKey(const ValueKey('bottom-navigation-/nikah'));
    final semantics = tester.widget<Semantics>(
      find.ancestor(of: tab, matching: find.byType(Semantics)).first,
    );
    expect(semantics.properties.selected, isTrue);
  }

  for (final width in [390.0, 1440.0]) {
    testWidgets('compact home tile opens the existing Nikah page at $width', (
      tester,
    ) async {
      final repo = FakeNikah();
      final container = await mount(tester, repo, width: width);
      final router = container.read(routerProvider);
      final tile = find.byKey(const ValueKey('nikah-home-tile'));
      expect(find.byType(NikahHomeCard), findsNothing);
      expect(find.byKey(const ValueKey('nikah-register')), findsNothing);
      expect(find.byKey(const ValueKey('nikah-browse')), findsNothing);
      expect(tester.getSize(tile).height, inInclusiveRange(48, 80));
      await capturePage(tester, 'nikah_tile_home_${width.toInt()}');
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        '/nikah/coming-soon',
      );
      expect(find.byType(NikahComingSoonPage), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(nikahComingSoonMessage), findsOneWidget);
      if (width < 768) {
        expect(find.byType(SanctuaryMobileNavigation), findsOneWidget);
        expectNikahSelected(tester);
      }
      expect(repo.calls, isEmpty);
      await tester.tap(find.text('Return home'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/');
      expect(find.byKey(const ValueKey('nikah-home-tile')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets(
      'Nikah tab and tile share selection and safe area on $platform',
      (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        try {
          final inset = platform == TargetPlatform.iOS ? 34.0 : 24.0;
          final repo = FakeNikah();
          final container = await mount(tester, repo, bottomInset: inset);
          final router = container.read(routerProvider);
          final navigation = find.byType(SanctuaryMobileNavigation);
          expect(
            find.descendant(of: navigation, matching: find.text('Remembrance')),
            findsNothing,
          );
          expect(
            tester
                .widgetList<InkWell>(
                  find.descendant(
                    of: navigation,
                    matching: find.byType(InkWell),
                  ),
                )
                .map((widget) => widget.key),
            const [
              ValueKey('bottom-navigation-/'),
              ValueKey('bottom-navigation-/book'),
              ValueKey('bottom-navigation-/nikah'),
              ValueKey('bottom-navigation-/?section=guide'),
            ],
          );
          final tab = find.byKey(const ValueKey('bottom-navigation-/nikah'));
          expect(tester.getBottomRight(tab).dy, lessThanOrEqualTo(844 - inset));
          await tester.tap(tab);
          await tester.pumpAndSettle();
          expectNikahSelected(tester);
          expect(
            router.routeInformationProvider.value.uri.path,
            '/nikah/coming-soon',
          );
          await capturePage(tester, 'nikah_tab_${platform.name}');

          // Simulate the browser restoring the previous URL on back navigation.
          await router.routeInformationProvider.didPushRouteInformation(
            RouteInformation(uri: Uri.parse('/')),
          );
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, '/');
          final tile = find.byKey(const ValueKey('nikah-home-tile'));
          await tester.ensureVisible(tile);
          await tester.tap(tile);
          await tester.pumpAndSettle();
          expectNikahSelected(tester);
          expect(find.byType(NikahComingSoonPage), findsOneWidget);
          expect(find.byType(Scaffold), findsOneWidget);
          expect(repo.calls, isEmpty);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );
  }

  for (final signedIn in [false, true]) {
    testWidgets('launched Nikah keeps authentication signedIn=$signedIn', (
      tester,
    ) async {
      final repo = FakeNikah();
      final container = await mount(
        tester,
        repo,
        signedIn: signedIn,
        launched: true,
      );
      final router = container.read(routerProvider);
      await tester.tap(find.byKey(const ValueKey('bottom-navigation-/nikah')));
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        signedIn ? '/nikah' : '/login',
      );
      if (signedIn) {
        expectNikahSelected(tester);
        expect(find.byType(NikahBrowsePage), findsOneWidget);
        router.go('/nikah/register');
        await tester.pumpAndSettle();
        expect(
          router.routeInformationProvider.value.uri.path,
          '/nikah/register',
        );
        expectNikahSelected(tester);
      } else {
        expect(
          router.routeInformationProvider.value.uri.queryParameters['next'],
          '/nikah',
        );
        expect(repo.calls, isEmpty);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  testWidgets('My Bookings keeps the original Nikah registration dialog', (
    tester,
  ) async {
    final repo = FakeNikah();
    final container = await mount(tester, repo, signedIn: true);
    container.read(routerProvider).go('/my-bookings');
    await tester.pumpAndSettle();
    expect(find.byType(NikahHomeCard), findsOneWidget);
    final register = find.byKey(const ValueKey('nikah-register'));
    await tester.ensureVisible(register);
    await tester.tap(register);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('nikah-coming-soon-dialog')),
      findsOneWidget,
    );
    expect(find.text(nikahComingSoonMessage), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(repo.calls, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  for (final signedIn in [false, true]) {
    testWidgets(
      'unreleased public Nikah deep links stay closed signedIn=$signedIn',
      (tester) async {
        final repo = FakeNikah();
        final container = await mount(tester, repo, signedIn: signedIn);
        final router = container.read(routerProvider);
        for (final path in [
          '/nikah',
          '/nikah/register',
          '/nikah/my-profile',
          '/nikah/matches',
          '/nikah/contacts',
          '/nikah/profiles/NK-DEMO11',
        ]) {
          router.go(path);
          await tester.pumpAndSettle();
          expect(
            router.routeInformationProvider.value.uri.path,
            '/nikah/coming-soon',
          );
          expect(find.byType(NikahComingSoonPage), findsOneWidget);
          expect(repo.calls, isEmpty);
        }
        await tester.tap(find.text('Return home'));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  }

  testWidgets(
    'Malayalam coming soon and enlarged narrow layout remain readable',
    (tester) async {
      final repo = FakeNikah();
      await mount(tester, repo, width: 320);
      AppLanguage.select(tester.element(find.byType(Scaffold).first), 'ml');
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      final button = find.byKey(const ValueKey('nikah-home-tile'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        find.text(translateMalayalam(nikahComingSoonMessage)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      expect(repo.calls, isEmpty);
      expectNikahSelected(tester);
      final home = find.byKey(const ValueKey('bottom-navigation-/'));
      await tester.tap(home);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
