import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/app.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/features/nikah/application/nikah_launch.dart';
import 'package:keekot_thangal/features/nikah/application/nikah_providers.dart';
import 'package:keekot_thangal/features/nikah/presentation/nikah_coming_soon.dart';
import 'package:keekot_thangal/features/nikah/presentation/nikah_coming_soon_button.dart';

import 'fixtures.dart';
import 'nikah_test.dart' show FakeNikah;
import 'widget_test.dart' show captureKey, capturePage;

void main() {
  setUpAll(() async {
    await loadDeferredRouteLibraries();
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
    bool? launched,
  }) async {
    tester.view.physicalSize = Size(width, 1450);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: ProviderScope(
          overrides: [
            if (launched != null)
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

  for (final width in [390.0, 1440.0]) {
    testWidgets(
      'homepage registration and browsing open the signed-in journeys at $width',
      (tester) async {
        final repo = FakeNikah();
        final container = await mount(
          tester,
          repo,
          width: width,
          signedIn: true,
        );
        final router = container.read(routerProvider);
        await capturePage(tester, 'nikah_home_${width.toInt()}');
        if (width == 390) {
          await tester.tap(
            find.byKey(const ValueKey('bottom-navigation-/nikah')),
          );
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, '/nikah');
          expect(repo.calls, contains('browse'));
          final register = find.widgetWithText(
            OutlinedButton,
            'Register Profile',
          );
          await tester.ensureVisible(register);
          await tester.tap(register);
          await tester.pumpAndSettle();
          expect(
            router.routeInformationProvider.value.uri.path,
            '/nikah/register',
          );
          expect(repo.calls, contains('mine'));
          expect(tester.takeException(), isNull);
        } else {
          for (final (action, path, operation) in [
            ('nikah-register', '/nikah/register', 'mine'),
            ('nikah-browse', '/nikah', 'browse'),
          ]) {
            final button = find.byKey(ValueKey(action));
            await tester.ensureVisible(button);
            await tester.pumpAndSettle();
            await tester.tap(button);
            await tester.pumpAndSettle();
            expect(router.routeInformationProvider.value.uri.path, path);
            expect(repo.calls, contains(operation));
            expect(tester.takeException(), isNull);
            router.go('/');
            await tester.pumpAndSettle();
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'homepage Nikah actions show coming soon at $width without login or backend calls',
      (tester) async {
        final repo = FakeNikah();
        final container = await mount(
          tester,
          repo,
          width: width,
          launched: false,
        );
        expect(tester.takeException(), isNull);
        await capturePage(tester, 'nikah_home_${width.toInt()}');
        if (width == 390) {
          for (final key in ['home-nikah-tile', 'nikah-coming-soon']) {
            final target = find.byKey(ValueKey(key));
            await tester.ensureVisible(target);
            await tester.tap(target);
            await tester.pumpAndSettle();
            expect(find.text(nikahComingSoonMessage), findsOneWidget);
            expect(repo.calls, isEmpty);
            await tester.tap(find.text('Got it'));
            await tester.pumpAndSettle();
          }
          await tester.tap(
            find.byKey(const ValueKey('bottom-navigation-/nikah')),
          );
          await tester.pumpAndSettle();
          expect(
            container
                .read(routerProvider)
                .routeInformationProvider
                .value
                .uri
                .path,
            '/nikah/coming-soon',
          );
          expect(repo.calls, isEmpty);
          await tester.tap(find.text('Return home'));
          await tester.pumpAndSettle();
        } else {
          for (final action in [
            'nikah-coming-soon',
            'nikah-register',
            'nikah-browse',
          ]) {
            final button = find.byKey(ValueKey(action));
            await tester.ensureVisible(button);
            await tester.pumpAndSettle();
            await tester.tap(button);
            await tester.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('nikah-coming-soon-dialog')),
              findsOneWidget,
            );
            expect(find.text(nikahComingSoonMessage), findsOneWidget);
            expect(
              container
                  .read(routerProvider)
                  .routeInformationProvider
                  .value
                  .uri
                  .path,
              '/',
            );
            expect(repo.calls, isEmpty);
            if (action == 'nikah-register') {
              await capturePage(tester, 'nikah_coming_soon_${width.toInt()}');
              await tester.sendKeyEvent(LogicalKeyboardKey.escape);
            } else {
              await tester.tap(find.text('Got it'));
            }
            await tester.pumpAndSettle();
            expect(find.byType(AlertDialog), findsNothing);
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  }

  testWidgets(
    'gold shimmer pauses between passes and respects reduced motion',
    (tester) async {
      Future<void> mountButton({required bool reduceMotion}) =>
          tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: reduceMotion),
                child: const Center(child: NikahComingSoonButton()),
              ),
            ),
          );

      await mountButton(reduceMotion: false);
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isTrue);

      await mountButton(reduceMotion: true);
      await tester.pump(const Duration(seconds: 4));
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('Coming soon'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final signedIn in [false, true]) {
    testWidgets(
      'public Nikah deep links stay closed by default signedIn=$signedIn',
      (tester) async {
        final repo = FakeNikah();
        final container = await mount(
          tester,
          repo,
          signedIn: signedIn,
          launched: false,
        );
        final router = container.read(routerProvider);
        for (final path in [
          '/nikah/coming-soon',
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
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  }

  testWidgets(
    'Malayalam coming soon and enlarged narrow layout remain readable',
    (tester) async {
      final repo = FakeNikah();
      final container = await mount(tester, repo, width: 320, launched: false);
      AppLanguage.select(tester.element(find.byType(Scaffold).first), 'ml');
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      final button = find.byKey(const ValueKey('bottom-navigation-/nikah'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        find.text(translateMalayalam(nikahComingSoonMessage)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      expect(repo.calls, isEmpty);
      final returnHome = find.text(translateMalayalam('Return home'));
      await tester.ensureVisible(returnHome);
      await tester.tap(returnHome);
      await tester.pumpAndSettle();
      final router = container.read(routerProvider);
      expect(router.routeInformationProvider.value.uri.path, '/');
      router.go('/nikah/register');
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        '/nikah/coming-soon',
      );
      expect(repo.calls, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
