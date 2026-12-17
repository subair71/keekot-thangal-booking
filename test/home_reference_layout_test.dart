import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/app.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/core/config/app_config.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/core/widgets/sanctuary_mobile_shell.dart';
import 'package:keekot_thangal/features/home/presentation/home_welcome_hero.dart';
import 'package:keekot_thangal/app/app_brand.dart';
import 'package:keekot_thangal/features/contact/presentation/sanctuary_location_card.dart';
import 'package:keekot_thangal/features/home/presentation/media/sanctuary_video_archive.dart';
import 'package:keekot_thangal/features/home/presentation/media/video_catalog.dart';
import 'package:keekot_thangal/features/home/presentation/media/video_gallery.dart';

import 'fixtures.dart';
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
      'Newsreader': 'assets/fonts/Newsreader.ttf',
      'Plus Jakarta Sans': 'assets/fonts/PlusJakartaSans.ttf',
      'Noto Sans Malayalam': 'assets/fonts/NotoSansMalayalam.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(
        entry.key,
      )..addFont(rootBundle.load(entry.value))).load();
    }
  });
  for (final language in ['en', 'ml']) {
    testWidgets(
      'home video shortcuts open the gallery in $language',
      (tester) async {
        final container = await _mount(tester, 390);
        final router = container.read(routerProvider);
        AppLanguage.select(
          tester.element(find.byType(HomeWelcomeHero)),
          language,
        );
        await tester.pumpAndSettle();

        final heroContext = tester.element(find.byType(HomeWelcomeHero));
        final paragraph = tr(
          heroContext,
          'Plan a reverent visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for spiritual counsel, guidance, and authentic dua at the sanctified family bungalow.',
        );
        expect(find.text(paragraph), findsOneWidget);
        final noticeTitle = tr(heroContext, 'Visit notice');
        final reminder = tr(
          heroContext,
          'Check the date and time on your pass before you travel.',
        );
        final noticeLine = find.text('$noticeTitle · $reminder');
        // Phones wrap the notice instead of scrolling it.
        expect(tester.widget<Text>(noticeLine).maxLines, isNull);

        final archive = find.byType(SanctuaryVideoArchive);
        await tester.scrollUntilVisible(
          archive,
          200,
          scrollable: find
              .descendant(
                of: find.byKey(const PageStorageKey('sanctuary-mobile-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        final context = tester.element(archive);
        final heading = find.text(tr(context, 'Sanctuary videos'));
        final visitHeading = find.text(tr(context, 'Before your visit'));
        expect(
          tester.getBottomLeft(archive).dy,
          lessThan(tester.getTopLeft(visitHeading).dy),
        );
        final thumbnail = find.byKey(
          ValueKey('long-video-${maqamVideos.first.id}'),
        );
        final cardWidth = (tester.getSize(archive).width - 12) / 2;
        expect(tester.getSize(thumbnail), Size(cardWidth, cardWidth * 9 / 16));
        final style = tester.widget<Text>(heading).style!;
        final themeHeading = Theme.of(context).textTheme.headlineSmall!;
        expect(style.fontSize, themeHeading.fontSize);
        expect(style.fontFamily, themeHeading.fontFamily);
        expect(
          tester.widget<SanctuaryVideoArchive>(archive).loadThumbnails,
          isTrue,
        );
        await capturePage(tester, 'home-video-shortcut-$language');

        final shorts = find.byKey(const ValueKey('archive-Shorts'));
        await tester.tap(shorts);
        await tester.pumpAndSettle();
        expect(
          find.byType(GalleryVideoCard),
          findsNWidgets(maqamVideos.where((v) => v.isShort).length),
        );
        expect(
          tester.getSize(find.byType(GalleryVideoCard).first),
          const Size(99, 176),
        );
        final link = find.text(tr(context, 'View all'));
        await tester.tap(link);
        await tester.pumpAndSettle();
        expect(find.byType(VideoGalleryPage).hitTestable(), findsOneWidget);
        expect(router.canPop(), isTrue);
        router.pop();
        await tester.pumpAndSettle();
        expect(archive, findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }
  testWidgets('desktop home shortcut opens the video page and returns home', (
    tester,
  ) async {
    final container = await _mount(tester, 1280);
    final link = find.byType(VideoGalleryLink);
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.byType(VideoGalleryPage), findsOneWidget);
    expect(link, findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(link, findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  for (final width in [360.0, 390.0, 430.0]) {
    testWidgets(
      'The public-site mobile hero keeps the original photo, booking and menu at $width',
      (tester) async {
        final container = await _mount(tester, width);
        final button = find.byKey(const ValueKey('home-hero-booking'));
        expect(button.hitTestable(), findsOneWidget);
        expect(
          find.text('A peaceful place.\nA heartfelt visit.'),
          findsOneWidget,
        );
        final image = find.descendant(
          of: find.byType(HomeWelcomeHero),
          matching: find.byType(Image),
        );
        expect(
          tester
              .widgetList<Image>(image)
              .any(
                (i) =>
                    _unwrapResize(i.image) ==
                        const AssetImage(
                          'assets/brand/maqam-hero-compact.webp',
                        ) &&
                    i.fit == BoxFit.cover &&
                    i.alignment == Alignment.center,
              ),
          isTrue,
        );
        final dock = find.byType(SanctuaryMobileNavigation);
        expect(
          find.descendant(of: dock, matching: find.byType(InkWell)),
          findsNWidgets(5),
        );
        final menu = find.byKey(const ValueKey('header-menu'));
        final hero = tester.getRect(find.byType(HomeWelcomeHero));
        expect(hero.width, width);
        expect(hero.height, lessThanOrEqualTo(600));
        final type = Theme.of(tester.element(button)).textTheme;
        final heading = tester.widget<Text>(
          find.text('A peaceful place.\nA heartfelt visit.'),
        );
        expect(heading.style?.fontSize, type.headlineLarge?.fontSize);
        expect(heading.style?.fontFamily, type.headlineLarge?.fontFamily);
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        expect(
          tester.getBottomLeft(menu.hitTestable()).dy,
          lessThanOrEqualTo(hero.top),
        );
        expect(hero.contains(tester.getCenter(button)), isTrue);
        expect(
          find.text(
            'Plan a reverent visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for spiritual counsel, guidance, and authentic dua at the sanctified family bungalow.',
          ),
          findsOneWidget,
        );
        final notice = find.text(
          'Visit notice · Check the date and time on your pass before you travel.',
        );
        expect(tester.widget<Text>(notice).maxLines, isNull);
        // Premium redesign: today's hours sit in the floating visit card
        // inside the hero, and the notice follows the hero.
        final hours = find.byKey(const ValueKey('home-visiting-hours'));
        expect(tester.getTopLeft(notice).dy, greaterThan(hero.bottom));
        expect(hero.contains(tester.getCenter(hours)), isTrue);
        expect(MediaQuery.textScalerOf(tester.element(button)).scale(16), 18);
        await capturePage(tester, 'home-original-photos-${width.toInt()}');
        // A shorter viewport puts the hero header fully above the visible area.
        tester.view.physicalSize = Size(width, 590);
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(const PageStorageKey('sanctuary-mobile-scroll')),
          const Offset(0, -380),
        );
        await tester.pumpAndSettle();
        expect(menu.hitTestable(), findsOneWidget);
        expect(
          find
              .descendant(
                of: find.byKey(const ValueKey('home-pinned-header')),
                matching: menu,
              )
              .hitTestable(),
          findsOneWidget,
        );
        container.read(routerProvider).go('/?section=videos');
        await tester.pumpAndSettle();
        expect(
          container
              .read(routerProvider)
              .routeInformationProvider
              .value
              .uri
              .path,
          '/videos',
        );
        expect(find.text('Play recording'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      },
    );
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
          .widget<ScrollView>(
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
        ('My pass', '/my-bookings'),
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
    'visitor login keeps the PDF authentication layout while the keyboard opens and closes',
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
      expect(find.byType(SanctuaryMobileNavigation), findsNothing);
      container.read(routerProvider).go('/');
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
      expect(find.text('Find the Maqam'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SanctuaryLocationCard),
          matching: find.text(AppBrand.name),
        ),
        findsOneWidget,
      );
      expect(
        find.text('Chavakkad, Thrissur District, Kerala 680506, India.'),
        findsOneWidget,
      );
      expect(
        find.text('Khadim Desk Assistance available daily 8:30 AM – 8:30 PM'),
        findsOneWidget,
      );
      expect(find.text('Send an enquiry'), findsOneWidget);
      final maps = find.text('Open in Google Maps');
      await tester.ensureVisible(maps);
      await tester.tap(maps);
      await tester.pumpAndSettle();
      expect(Uri.parse(opened.single).scheme, 'https');

      const email = 'keekkottbungalowonline@gmail.com';
      expect(find.text('Email the Maqam'), findsOneWidget);
      final openEmail = find.text('Open email app');
      await tester.ensureVisible(openEmail);
      await tester.tap(openEmail);
      await tester.pumpAndSettle();
      expect(opened.last, 'mailto:$email');
      final enquiry = find.text('Send an enquiry');
      await tester.ensureVisible(enquiry);
      await tester.tap(enquiry);
      await tester.pumpAndSettle();
      expect(find.text('Your message'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    },
  );
}

ImageProvider<Object> _unwrapResize(ImageProvider<Object> image) =>
    image is ResizeImage ? image.imageProvider : image;
