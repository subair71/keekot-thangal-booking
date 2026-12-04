import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/features/home/presentation/media/sanctuary_video_archive.dart';
import 'package:keekot_thangal/features/home/presentation/media/video_gallery.dart';
import 'package:keekot_thangal/features/home/presentation/media/video_catalog.dart';

void main() {
  testWidgets(
    'mobile gallery builds thumbnails as recordings scroll into view',
    (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(720, 960);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(body: VideoGalleryPage()),
        ),
      );
      await tester.pumpAndSettle();
      final rows = find.byType(ListTile);
      final last = find.text(maqamVideos.last.localizedTitle('en'));
      expect(
        rows.evaluate().length,
        inInclusiveRange(1, maqamVideos.length - 2),
      );
      expect(last, findsNothing);
      final thumbnail = tester.widget<Image>(
        find.descendant(of: rows.first, matching: find.byType(Image)),
      );
      expect((thumbnail.image as ResizeImage).height, 88);
      await tester.scrollUntilVisible(last, 200);
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close video'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('desktop carousel does not animate in a backgrounded app', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: VideoGallery()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final carousel = tester.widget<ListView>(
      find.byWidgetPredicate((w) => w is ListView && w.controller != null),
    );
    final controller = carousel.controller!;
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    final offset = controller.offset;
    expect(offset, greaterThan(0));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(const Duration(seconds: 8));
    expect(controller.offset, offset);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(offset));
    await tester.pumpWidget(const SizedBox());
  });

  for (final language in ['en', 'ml']) {
    testWidgets(
      'Home archive omits marked labels and opens gallery in $language',
      (tester) async {
        final locale = ValueNotifier(language);
        addTearDown(locale.dispose);
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(
                body: SingleChildScrollView(child: SanctuaryVideoArchive()),
              ),
            ),
            GoRoute(
              path: '/videos',
              builder: (_, _) => const Scaffold(body: VideoGalleryPage()),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            child: AppLanguage(
              notifier: locale,
              child: MaterialApp.router(
                theme: buildTheme(),
                routerConfig: router,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(SanctuaryVideoArchive));
        for (final label in [
          'Full-length videos from Keekkott Bungalow Online',
          'Full-length recordings',
          'YouTube · Full video',
          'Watch on YouTube',
          'Browse sanctuary recordings',
        ]) {
          expect(find.text(tr(context, label)), findsNothing);
        }
        final videos = maqamVideos.where((v) => !v.isShort);
        expect(find.text(tr(context, 'Sanctuary videos')), findsOneWidget);
        expect(
          find.byTooltip(
            '${tr(context, 'Watch on YouTube')}: ${videos.first.localizedTitle(language)}',
          ),
          findsOneWidget,
        );
        final browse = find.byTooltip(
          tr(context, 'Browse sanctuary recordings'),
        );
        await tester.tap(browse);
        await tester.pumpAndSettle();
        expect(find.byType(VideoGallery), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(browse, findsOneWidget);
      },
    );
  }

  testWidgets(
    'long video selection changes player and its direct YouTube link',
    (tester) async {
      String? opened;
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method == 'launch') {
          opened = (call.arguments as Map)['url'] as String;
        }
        return true;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildTheme(),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: SanctuaryVideoArchive(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final video in maqamVideos) {
        expect(
          find.byKey(ValueKey('long-video-${video.id}')),
          video.isShort ? findsNothing : findsOneWidget,
        );
      }
      final target = maqamVideos.where((v) => !v.isShort).elementAt(2);
      final card = find.byKey(ValueKey('long-video-${target.id}'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey('youtube-player-${target.id}')),
        findsOneWidget,
      );
      final watch = find.byKey(const ValueKey('watch-featured-youtube'));
      await tester.ensureVisible(watch);
      await tester.tap(watch);
      await tester.pumpAndSettle();
      expect(opened, 'https://www.youtube.com/watch?v=${target.id}');
      expect(find.text('Coming soon'), findsNothing);
      expect(find.textContaining('05:40'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed external video launch gives useful feedback', (
    tester,
  ) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => false,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(child: SanctuaryVideoArchive()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final watch = find.byKey(const ValueKey('watch-featured-youtube'));
    await tester.ensureVisible(watch);
    await tester.tap(watch);
    await tester.pumpAndSettle();
    expect(
      find.text('Unable to open YouTube. Please try again.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
