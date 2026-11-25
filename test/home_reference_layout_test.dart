import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/app.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/core/config/app_config.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/core/widgets/sanctuary_mobile_shell.dart';
import 'package:keekot_thangal/features/home/presentation/home_hero_foliage.dart';
import 'package:keekot_thangal/features/home/presentation/home_welcome_hero.dart';
import 'package:keekot_thangal/features/home/presentation/media/video_catalog.dart';
import 'package:keekot_thangal/features/home/presentation/media/video_gallery.dart';

import 'fixtures.dart';
import 'navigation_helpers.dart';
import 'navigation_drawer_test.dart'
    show NavigationNotices, drawerText, revealNavigation;
import 'widget_test.dart' show captureKey, capturePage;

class _HomePreviewConfig extends AppConfig {
  @override
  String get environment => 'production';
}

Future<ProviderContainer> _mount(
  WidgetTester tester,
  double width, {
  FakeAuth? auth,
}) async {
  tester.view.physicalSize = Size(width, width == 390 ? 844 : 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(_HomePreviewConfig()),
      authRepositoryProvider.overrideWithValue(auth ?? FakeAuth(user: null)),
      notificationRepositoryProvider.overrideWithValue(NavigationNotices()),
      bookingRepositoryProvider.overrideWithValue(FakeBookings()),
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
  return container;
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
  testWidgets('mobile Home loads recording images on reaching the archive', (
    tester,
  ) async {
    final container = await _mount(tester, 390);
    final thumbnails = find.byWidgetPredicate((widget) {
      if (widget is! Image) return false;
      final provider = widget.image;
      return provider is NetworkImage &&
          Uri.parse(provider.url).host == 'i.ytimg.com';
    }, skipOffstage: false);
    expect(thumbnails, findsNothing);
    container.read(routerProvider).go('/?section=videos');
    await tester.pumpAndSettle();
    expect(
      thumbnails,
      findsNWidgets(maqamVideos.where((v) => !v.isShort).length),
    );
    expect(
      find.byKey(ValueKey('long-video-${maqamVideos.first.id}')).hitTestable(),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });

  testWidgets('hero foliage loops behind the CTA and rests offscreen', (
    tester,
  ) async {
    await _mount(tester, 390);
    final foliage = find.byType(HomeHeroFoliage);
    final transform = find.descendant(
      of: foliage,
      matching: find.byType(Transform),
    );
    Matrix4 position() => tester.widget<Transform>(transform).transform;
    final button = find.byKey(const ValueKey('home-hero-booking'));
    final heading = find.text('A peaceful place.\nA heartfelt visit.');
    final buttonBounds = tester.getRect(button);
    final headingBounds = tester.getRect(heading);
    final start = position();
    await tester.pump(const Duration(milliseconds: 800));
    expect(position(), isNot(start));
    expect(tester.getRect(button), buttonBounds);
    expect(tester.getRect(heading), headingBounds);
    expect(button.hitTestable(), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 6200));
    expect(position(), start);

    final scroll = tester
        .widget<CustomScrollView>(
          find.byKey(const PageStorageKey('sanctuary-mobile-scroll')),
        )
        .controller!;
    scroll.jumpTo(tester.getSize(find.byType(HomeWelcomeHero)).height + 40);
    await tester.pump();
    final paused = position();
    await tester.pump(const Duration(milliseconds: 600));
    expect(position(), paused);
    scroll.jumpTo(0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(position(), isNot(paused));

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpAndSettle();
    expect(foliage, findsNothing);
    expect(button.hitTestable(), findsOneWidget);
  });
  for (final width in [360.0, 390.0]) {
    for (final lang in ['en', 'ml']) {
      testWidgets(
        'Home overlay, dock and steps at ${width.toInt()} dp in $lang',
        (tester) async {
          final container = await _mount(tester, width);
          AppLanguage.select(tester.element(find.byType(Scaffold).first), lang);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          for (final scale in [1.0, 1.6]) {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            await tester.pumpAndSettle();
            final router = container.read(routerProvider);
            router.go('/?section=heritage');
            await tester.pumpAndSettle();
            final hero = tester.getRect(find.byType(HomeWelcomeHero));
            expect(hero.width, width);
            expect(hero.top, closeTo(0, 1));
            expect(hero.height, greaterThanOrEqualTo(384));
            expect(find.byType(SanctuaryAppBar), findsOneWidget);
            expect(
              hero.contains(
                tester.getCenter(find.byKey(const ValueKey('header-menu'))),
              ),
              isTrue,
            );
            expect(tester.takeException(), isNull);
            final platform = defaultTargetPlatform.name;
            final preview =
                'maqam_${platform}_${lang}_${width.toInt()}_${scale == 1 ? 'regular' : 'large'}';
            await capturePage(tester, '${preview}_expanded');
            final scroll = tester
                .widget<CustomScrollView>(
                  find.byKey(const PageStorageKey('sanctuary-mobile-scroll')),
                )
                .controller!;
            final menu = find.byKey(const ValueKey('header-menu'));
            final surface = tester
                .widget<Material>(
                  find.descendant(of: menu, matching: find.byType(Material)),
                )
                .color!;
            final icon = find.descendant(
              of: menu,
              matching: find.byIcon(Icons.menu),
            );
            final ink = IconTheme.of(tester.element(icon)).color!;
            expect(surface.a, 1.0);
            final luminances = [
              surface.computeLuminance(),
              ink.computeLuminance(),
            ]..sort();
            expect(
              (luminances.last + 0.05) / (luminances.first + 0.05),
              greaterThanOrEqualTo(3.0),
            );
            final dock = find.byType(SanctuaryMobileNavigation);
            final dockRect = tester.getRect(dock);
            final expandedHeight = tester
                .getSize(find.byType(SanctuaryAppBar))
                .height;
            scroll.jumpTo(expandedHeight - 32);
            await tester.pumpAndSettle();
            expect(menu.hitTestable(), findsOneWidget);
            final menuLabel = tr(tester.element(dock), 'Menu');
            expect(
              find.semantics.byPredicate(
                (node) => node.tooltip == menuLabel || node.label == menuLabel,
              ),
              findsOne,
            );
            await capturePage(tester, '${preview}_transition');
            scroll.jumpTo(hero.height + 28);
            await tester.pumpAndSettle();
            scroll.jumpTo(scroll.offset - 14);
            await tester.pumpAndSettle();
            final pinned = find.byKey(const ValueKey('home-pinned-header'));
            expect(tester.getTopLeft(pinned).dy, 0);
            if (scale == 1) {
              expect(tester.getSize(pinned).height, inInclusiveRange(48, 56));
            }
            expect(menu.hitTestable(), findsOneWidget);
            await capturePage(tester, '${preview}_pinned');
            final previousOffset = scroll.offset;
            await tester.tap(menu.hitTestable());
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(const ValueKey('close-navigation')));
            await tester.pumpAndSettle();
            expect(scroll.offset, previousOffset);
            await tester.tap(
              find.byKey(const ValueKey('bottom-navigation-/book')),
            );
            await tester.pumpAndSettle();
            await acknowledgeVisitNotice(tester);
            final sheet = find.byKey(const ValueKey('home-booking-close'));
            final sheetRoute = ModalRoute.of(tester.element(sheet));
            if (defaultTargetPlatform == TargetPlatform.iOS) {
              expect(sheetRoute, isA<CupertinoSheetRoute<String>>());
            } else {
              expect(sheetRoute, isA<ModalBottomSheetRoute<String>>());
            }
            await tester.binding.handlePopRoute();
            await tester.pumpAndSettle();
            expect(scroll.offset, previousOffset);
            final step = find.byKey(const ValueKey('visit-step-2'));
            await tester.ensureVisible(step);
            await tester.pumpAndSettle();
            await tester.tap(step);
            await tester.pumpAndSettle();
            expect(
              find.text(tr(tester.element(step), 'Quick Mobile Verification')),
              findsOneWidget,
            );
            final faqTitle = tr(
              tester.element(step),
              'Frequently Asked Questions',
            );
            expect(find.text(faqTitle), findsNothing);
            if (scale == 1) {
              final menu = find.byKey(const ValueKey('header-menu'));
              final link = find.widgetWithText(
                ListTile,
                tr(tester.element(step), 'FAQ'),
              );
              await tester.ensureVisible(menu);
              await tester.tap(menu);
              await tester.pumpAndSettle();
              await tester.ensureVisible(link);
              await tester.tap(link);
            } else {
              router.go('/?section=questions');
            }
            await tester.pumpAndSettle();
            expect(router.routeInformationProvider.value.uri.path, '/faq');
            expect(find.text(faqTitle).hitTestable(), findsOneWidget);
            expect(tester.getRect(dock), dockRect);
            await capturePage(tester, '${preview}_faq');
            router.go('/?section=videos');
            await tester.pumpAndSettle();
            final heading = find.text(
              tr(tester.element(dock), 'Sanctified Visual Archive'),
            );
            expect(
              tester.getTopLeft(heading).dy,
              greaterThanOrEqualTo(tester.getBottomLeft(pinned).dy),
            );
            expect(
              tester.getTopLeft(heading).dy,
              lessThan(tester.view.physicalSize.height / 2),
            );
            final shorts = find.byKey(const ValueKey('archive-Shorts'));
            await tester.ensureVisible(shorts);
            await tester.pumpAndSettle();
            await tester.tap(shorts);
            await tester.pumpAndSettle();
            expect(
              find.byType(GalleryVideoCard),
              findsNWidgets(maqamVideos.where((v) => v.isShort).length),
            );
            expect(tester.takeException(), isNull);
          }
          await tester.pumpWidget(const SizedBox.shrink());
          container.dispose();
          await tester.pump();
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
        }),
      );
    }
  }
  testWidgets(
    'Home shortcuts live in the menu before and after scrolling',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 20);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      final container = await _mount(tester, 390, auth: FakeAuth());
      final router = container.read(routerProvider);
      final scroll = tester
          .widget<CustomScrollView>(
            find.byKey(const PageStorageKey('sanctuary-mobile-scroll')),
          )
          .controller!;
      final menu = find.byKey(const ValueKey('header-menu')).hitTestable();
      for (final offset in [0.0, 400.0]) {
        scroll.jumpTo(offset);
        await tester.pumpAndSettle();
        final header = find.byType(SanctuaryAppBar);
        for (final icon in [
          Icons.confirmation_number_outlined,
          Icons.notifications_none,
        ]) {
          expect(
            find.descendant(of: header, matching: find.byIcon(icon)),
            findsNothing,
          );
        }
        expect(menu, findsOneWidget);
        expect(tester.getTopLeft(menu).dy, greaterThanOrEqualTo(24));
      }
      for (final (label, path) in [
        ('Notifications', '/notifications'),
        ('My Pass', '/my-bookings'),
      ]) {
        await tester.tap(menu);
        await tester.pumpAndSettle();
        final link = find.widgetWithText(ListTile, label);
        await revealNavigation(tester, link);
        await tester.tap(link);
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, path);
        if (path == '/notifications') {
          router.go('/');
          await tester.pumpAndSettle();
        }
      }
      expect(find.byType(SanctuaryMobileNavigation), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.pump();
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'visitor login hides the dock while the keyboard is open',
    (tester) async {
      final container = await _mount(tester, 360);
      await tester.tap(find.byKey(const ValueKey('header-menu')).hitTestable());
      await tester.pumpAndSettle();
      final login = find.widgetWithText(ListTile, 'Visitor login');
      await revealNavigation(tester, login);
      await tester.tap(login);
      await tester.pumpAndSettle();
      expect(
        container.read(routerProvider).routeInformationProvider.value.uri.path,
        '/login',
      );
      await tester.showKeyboard(find.byType(TextField).first);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(find.byType(SanctuaryMobileNavigation), findsNothing);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.byType(SanctuaryMobileNavigation), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.pump();
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('narrow desktop home uses its desktop header and drawer', (
    tester,
  ) async {
    final container = await _mount(tester, 360);
    expect(find.byType(SanctuaryMobileNavigation), findsNothing);
    expect(find.byType(SanctuaryAppBar), findsNothing);
    final appBar = tester.widget<Scaffold>(find.byType(Scaffold).first).appBar!;
    for (final icon in [
      Icons.notifications_none,
      Icons.confirmation_number_outlined,
    ]) {
      expect(
        find.descendant(of: find.byWidget(appBar), matching: find.byIcon(icon)),
        findsNothing,
      );
    }
    await tester.tap(find.byKey(const ValueKey('header-menu')));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScaffoldState>(find.byType(Scaffold).first).isEndDrawerOpen,
      isTrue,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump();
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets(
    'Contact us opens a separate page with directions, email, desk hours and the form',
    (tester) async {
      final container = await _mount(tester, 390);
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final opened = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method == 'launch') {
          opened.add((call.arguments as Map)['url'] as String);
        }
        return true;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      expect(find.text('SANCTUARY LOCATION'), findsNothing);
      expect(find.byKey(const ValueKey('home-get-directions')), findsNothing);
      expect(find.text('Plan your visit'), findsNothing);
      expect(find.text('Share booking link'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('header-menu')).hitTestable());
      await tester.pumpAndSettle();

      final contact = drawerText('Contact us');
      await revealNavigation(tester, contact);
      expect(drawerText('SANCTUARY LOCATION'), findsNothing);
      expect(drawerText('Open in Google Maps'), findsNothing);
      await tester.tap(contact);
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsNothing);
      expect(
        container.read(routerProvider).routeInformationProvider.value.uri.path,
        '/contact',
      );
      expect(find.text('SANCTUARY LOCATION'), findsOneWidget);
      expect(find.text('Keekkott Bungalow'), findsOneWidget);
      expect(
        find.text('Chavakkad, Thrissur District, Kerala 680506, India.'),
        findsOneWidget,
      );
      expect(
        find.text('Khadim Desk Assistance available daily 8:30 AM – 8:30 PM'),
        findsOneWidget,
      );
      expect(find.text('Your message'), findsOneWidget);
      final maps = find.text('Open in Google Maps');
      await tester.ensureVisible(maps);
      await tester.tap(maps);
      await tester.pumpAndSettle();
      expect(Uri.parse(opened.single).scheme, 'https');

      const email = 'keekkottbungalowonline@gmail.com';
      expect(find.text(email), findsOneWidget);
      final openEmail = find.text('Open email app');
      await tester.ensureVisible(openEmail);
      await tester.tap(openEmail);
      await tester.pumpAndSettle();
      expect(opened.last, 'mailto:$email');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    },
  );
}
