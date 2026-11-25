import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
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
  String text = reason,
  AppUser? user,
}) => ProviderScope(
  overrides: [authRepositoryProvider.overrideWithValue(FakeAuth(user: user))],
  child: MaterialApp(
    theme: buildTheme(),
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(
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
      expect(tester.widget<Text>(find.text(longReason)).maxLines, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  const admin = AppUser('admin', '+919999999999', admin: true);
  const malayalamReason = 'ഫോണിലൂടെ സന്ദർശനം ബുക്ക് ചെയ്യാം.';

  testWidgets('mobile admin notice fits one ticker line in about 76 pixels', (
    tester,
  ) async {
    await tester.pumpWidget(
      noticeCardApp(
        width: 361,
        user: admin,
        text: List.filled(8, malayalamReason).join(' '),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final card = find.byType(HomeNoticeCard);
    expect(tester.getSize(card).height, inInclusiveRange(72, 82));
    final style = tester
        .widget<NoticeReasonTicker>(find.byType(NoticeReasonTicker))
        .style;
    expect(style.fontSize, 16);
    expect(style.height! * style.fontSize!, 22);
    expect(style.fontWeight, FontWeight.w500);
    final title = tester.getRect(find.text('Important visit notice'));
    final edit = tester.getRect(
      find.byKey(const ValueKey('home-notice-edit-button')),
    );
    expect(title.right, lessThan(edit.left));
    expect(title.top, lessThan(edit.bottom));
    expect(find.byKey(const ValueKey('notice-reason-motion')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('large Malayalam text expands the card and keeps Edit visible', (
    tester,
  ) async {
    final language = ValueNotifier('ml');
    addTearDown(language.dispose);
    await tester.pumpWidget(
      AppLanguage(
        notifier: language,
        child: noticeCardApp(
          width: 288,
          textScale: 2,
          text: malayalamReason,
          reduceMotion: true,
          user: admin,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final card = tester.getRect(find.byType(HomeNoticeCard));
    final edit = find.byKey(const ValueKey('home-notice-edit-button'));
    expect(card.height, greaterThan(82));
    expect(edit.hitTestable(), findsOneWidget);
    expect(
      tester.getRect(edit).bottom,
      lessThanOrEqualTo(tester.getRect(find.text(malayalamReason)).top),
    );
    expect(tester.widget<Text>(find.text(malayalamReason)).maxLines, isNull);
    expect(noticeBackground(tester), const Color(0xFFFFDB57));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('wide cards retain the large announcement style', (tester) async {
    await tester.pumpWidget(noticeCardApp(width: 740));
    final style = tester
        .widget<NoticeReasonTicker>(find.byType(NoticeReasonTicker))
        .style;
    expect(style.fontSize, 48);
    expect(style.fontWeight, FontWeight.w700);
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
