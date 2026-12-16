import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/features/authentication/domain/auth_repository.dart';
import 'package:keekot_thangal/features/home/presentation/home_notice_banner.dart';
import 'package:keekot_thangal/features/home/presentation/notice_reason_ticker.dart';
import 'package:keekot_thangal/features/notifications/domain/home_notice.dart';

import 'fixtures.dart';

const reason = 'Visits postponed due to maintenance.';

Widget tickerApp({bool reduceMotion = false, String text = reason}) =>
    MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Center(
            child: SizedBox(
              width: 300,
              child: NoticeReasonTicker(
                text: text,
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
            ),
          ),
        ),
      ),
    );

double position(WidgetTester tester) => tester
    .widget<Transform>(find.byKey(const ValueKey('notice-reason-motion')))
    .transform
    .getTranslation()
    .x;

Widget noticeCardApp({
  bool reduceMotion = false,
  bool animate = true,
  bool tickerEnabled = true,
  double width = 343,
  double textScale = 1,
  double viewport = 1024,
  String text = reason,
  AppUser? user,
}) => ProviderScope(
  overrides: [authRepositoryProvider.overrideWithValue(FakeAuth(user: user))],
  child: MaterialApp(
    theme: buildTheme(),
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(
          size: Size(viewport, 800),
          disableAnimations: reduceMotion,
          textScaler: TextScaler.linear(textScale),
        ),
        child: TickerMode(
          enabled: tickerEnabled,
          child: Center(
            child: SizedBox(
              width: width,
              child: HomeNoticeCard(
                notice: HomeNotice(
                  visitDate: '2026-11-10',
                  reason: text,
                  active: true,
                ),
                animate: animate,
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

Color noticeBackground(WidgetTester tester) =>
    (tester
                .widget<DecoratedBox>(
                  find.byKey(const ValueKey('home-notice-highlight')),
                )
                .decoration
            as BoxDecoration)
        .color!;

void main() {
  setUpAll(() async {
    for (final font in {
      'Plus Jakarta Sans': 'PlusJakartaSans.ttf',
      'Noto Sans Malayalam': 'NotoSansMalayalam.ttf',
    }.entries) {
      final loader = FontLoader(font.key)
        ..addFont(rootBundle.load('assets/fonts/${font.value}'));
      await loader.load();
    }
  });
  testWidgets('reason moves left, loops, and stays a single clipped line', (
    tester,
  ) async {
    await tester.pumpWidget(tickerApp());
    await tester.pump();
    final initial = position(tester);
    expect(initial, 0);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(position(tester), lessThan(initial));
    final text = tester.widget<Text>(find.text(reason));
    expect(text.maxLines, 1);
    expect(text.softWrap, isFalse);
    await tester.pump(const Duration(minutes: 2));
    expect(position(tester), lessThanOrEqualTo(300));
    expect(
      position(tester),
      greaterThan(-tester.getSize(find.text(reason)).width - 25),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('hover pauses the reason and exit resumes it', (tester) async {
    await tester.pumpWidget(tickerApp());
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(NoticeReasonTicker)));
    await tester.pump();
    final paused = position(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(position(tester), paused);
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(position(tester), lessThan(paused));
    await mouse.removePointer();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'reduced motion stops scrolling and keeps the full reason readable',
    (tester) async {
      final longReason = List.filled(10, reason).join(' ');
      await tester.pumpWidget(tickerApp(text: longReason));
      await tester.pump();
      await tester.pumpWidget(tickerApp(text: longReason, reduceMotion: true));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('notice-reason-motion')), findsNothing);
      expect(find.text(longReason), findsOneWidget);
      expect(tester.widget<Text>(find.text(longReason)).maxLines, 1);
      final viewport = find.descendant(
        of: find.byType(NoticeReasonTicker),
        matching: find.byType(Scrollable),
      );
      await tester.drag(viewport, const Offset(-150, 0));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(viewport).position.pixels,
        greaterThan(0),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  const admin = AppUser('admin', '+919999999999', admin: true);
  const malayalamReason = 'ഫോണിലൂടെ സന്ദർശനം ബുക്ക് ചെയ്യാം.';

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'Mobile notice wraps Malayalam and keeps editing accessible at scale $scale',
      (tester) async {
        await tester.pumpWidget(
          noticeCardApp(
            width: 360,
            viewport: 390,
            user: admin,
            text: malayalamReason,
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        final text = tester.widget<Text>(find.textContaining(malayalamReason));
        expect(text.data, startsWith('Visit notice · '));
        // Phones wrap the notice in place rather than scrolling it.
        expect(text.maxLines, isNull);
        expect(text.softWrap, isNot(isFalse));
        expect(
          find.byKey(const ValueKey('notice-reason-motion')),
          findsNothing,
        );
        final edit = find.byTooltip('Edit notice');
        expect(edit.hitTestable(), findsOneWidget);
        expect(tester.getSize(edit).width, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets('wide notice keeps the date and the reason on one line', (
    tester,
  ) async {
    await tester.pumpWidget(
      noticeCardApp(width: 740, text: 'First line.\nSecond line.'),
    );
    final text = tester.widget<Text>(
      find.textContaining('First line. Second line.'),
    );
    expect(text.data, startsWith('Important visit notice · '));
    expect(text.maxLines, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('notice background pulses while text stays opaque', (
    tester,
  ) async {
    await tester.pumpWidget(noticeCardApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    final bright = noticeBackground(tester);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(noticeBackground(tester), isNot(bright));
    await tester.pump(const Duration(milliseconds: 1200));
    expect(noticeBackground(tester), bright);
    final entrance = find.ancestor(
      of: find.byKey(const ValueKey('home-notice-highlight')),
      matching: find.byType(Opacity),
    );
    expect(tester.widget<Opacity>(entrance.first).opacity, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final mode in ['reduced motion', 'static preview', 'inactive route']) {
    testWidgets('$mode stops the notice pulse', (tester) async {
      await tester.pumpWidget(noticeCardApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpWidget(
        noticeCardApp(
          reduceMotion: mode == 'reduced motion',
          animate: mode != 'static preview',
          tickerEnabled: mode != 'inactive route',
        ),
      );
      await tester.pumpAndSettle();
      final background = noticeBackground(tester);
      await tester.pump(const Duration(seconds: 4));
      expect(noticeBackground(tester), background);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
