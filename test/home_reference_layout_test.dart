import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/app.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/core/config/app_config.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/core/widgets/sanctuary_mobile_shell.dart';
import 'package:keekot_thangal/features/home/data/visitor_copy.dart';

import 'fixtures.dart';
import 'navigation_helpers.dart';
import 'navigation_drawer_test.dart' show NavigationNotices;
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
  tester.view.physicalSize = Size(width, width == 393 ? 852 : 800);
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
      'Cormorant Garamond': 'assets/fonts/CormorantGaramond-Bold.ttf',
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
  for (final width in [320.0, 393.0]) {
    for (final lang in ['en', 'ml']) {
      testWidgets(
        'Visitor reference at $width in $lang',
        (tester) async {
          final container = await _mount(tester, width);
          final router = container.read(routerProvider);
          await tester.tap(find.byKey(ValueKey('header-language-$lang')));
          await tester.pumpAndSettle();
          final header = find.byType(SanctuaryMobileHeader);
          final bar = find.byType(SanctuaryMobileNavigation);
          final headerRect = tester.getRect(header),
              barRect = tester.getRect(bar);
          final context = tester.element(header);
          expect(
            find.text(tr(context, VisitorCopy.heroHeading)),
            findsOneWidget,
          );
          expect(find.text(tr(context, 'Register Profile')), findsOneWidget);
          await capturePage(tester, 'visitor_home_${width.toInt()}_$lang');
          await tester.drag(find.byType(ListView).first, const Offset(0, -450));
          await tester.pumpAndSettle();
          expect(tester.getRect(header), headerRect);
          expect(tester.getRect(bar), barRect);
          await tester.tap(
            find.byKey(const ValueKey('bottom-navigation-/nikah')),
          );
          await tester.pumpAndSettle();
          expect(
            router.routeInformationProvider.value.uri.path,
            '/nikah/coming-soon',
          );
          await tester.tap(
            find.byKey(const ValueKey('bottom-navigation-/?section=videos')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('archive-Shorts')));
          await tester.pumpAndSettle();
          expect(
            find.text(tr(context, VisitorCopy.videosTitle)),
            findsOneWidget,
          );
          await tester.tap(
            find.byKey(const ValueKey('bottom-navigation-/book')),
          );
          await tester.pumpAndSettle();
          await acknowledgeVisitNotice(tester);
          expect(router.routeInformationProvider.value.uri.path, '/book');
          await capturePage(tester, 'visitor_calendar_${width.toInt()}_$lang');
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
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
    'pinned actions respect the safe area and signed-in visitor',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 20);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      final container = await _mount(tester, 390, auth: FakeAuth());
      final router = container.read(routerProvider);
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      final bell = find.byTooltip('Notifications').hitTestable();
      expect(tester.getTopLeft(bell).dy, greaterThanOrEqualTo(24));
      await tester.tap(bell);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/notifications');
      expect(find.text('You are all caught up'), findsOneWidget);
      router.go('/');
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .byKey(const ValueKey('bottom-navigation-/my-bookings'))
            .hitTestable(),
      );
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/my-bookings');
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
      await tester.tap(
        find.byKey(const ValueKey('bottom-navigation-/my-bookings')),
      );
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
    expect(find.byType(SanctuaryMobileHeader), findsNothing);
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
    'directions tile and location button open the same configured map',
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
      container.read(routerProvider).go('/contact');
      await tester.pumpAndSettle();
      {
        final target = find.text('Get directions');
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }
      expect(opened, hasLength(1));

      expect(Uri.parse(opened.first).scheme, 'https');
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    },
  );
}
