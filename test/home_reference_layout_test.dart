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
import 'package:keekot_thangal/features/home/presentation/media/video_catalog.dart';
import 'package:keekot_thangal/features/home/presentation/media/video_gallery.dart';

import 'fixtures.dart';
import 'widget_test.dart' show captureKey, capturePage;

class _HomePreviewConfig extends AppConfig {
  @override
  String get environment => 'production';
}

Future<ProviderContainer> _mount(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, width == 390 ? 844 : 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(_HomePreviewConfig()),
      authRepositoryProvider.overrideWithValue(FakeAuth(user: null)),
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
            expect(find.byType(SanctuaryMobileHeader), findsNothing);
            expect(
              hero.contains(
                tester.getCenter(find.byKey(const ValueKey('header-menu'))),
              ),
              isTrue,
            );
            expect(tester.takeException(), isNull);
            await capturePage(
              tester,
              'maqam_home_${lang}_${width.toInt()}_${scale == 1 ? 'regular' : 'large'}',
            );
            final step = find.byKey(const ValueKey('visit-step-2'));
            await tester.ensureVisible(step);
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
            router.go('/?section=videos');
            await tester.pumpAndSettle();
            final shorts = find.byKey(const ValueKey('archive-Shorts'));
            await tester.ensureVisible(shorts);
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
      );
    }
  }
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
      for (final label in ['Get directions', 'Open in Google Maps']) {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }
      expect(opened, hasLength(2));
      expect(opened.first, opened.last);
      expect(Uri.parse(opened.first).scheme, 'https');
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    },
  );
}
