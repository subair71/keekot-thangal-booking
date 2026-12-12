import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:keekot_thangal/features/authentication/domain/auth_repository.dart';
import 'mobile_route_audit_test.dart' show auditApp;
import 'widget_test.dart' show captureKey;

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    for (final family in {
      'Newsreader': 'assets/fonts/Newsreader.ttf',
      'Playfair Display': 'assets/fonts/PlayfairDisplay.ttf',
      'Plus Jakarta Sans': 'assets/fonts/PlusJakartaSans.ttf',
      'Noto Sans Malayalam': 'assets/fonts/NotoSansMalayalam.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(family.key)..addFont(rootBundle.load(family.value))).load();
    }
  });

  for (final screen in [
    ('/', 'en', '01-home'),
    ('/information', 'en', '02-visit-information'),
    ('/faq', 'ml', '03-malayalam-faq'),
    ('/contact', 'en', '04-contact'),
  ]) {
    testWidgets(screen.$3, (tester) async {
      await auditApp(tester, screen.$1, width: 400, height: 6400 / 9, language: screen.$2,
        account: const AppUser('screenshot-visitor', '+12025550134'), gallery: true);
      final context = captureKey.currentContext!;
      final assets = tester.widgetList<Image>(find.byType(Image))
          .map((widget) => widget.image).whereType<AssetImage>().toSet();
      await tester.runAsync(() async {
        for (final asset in assets) {
          await precacheImage(asset, context);
        }
      });
      await tester.pumpAndSettle();
      final boundary = context.findRenderObject() as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2.7);
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        final dir = await Directory('build/play-screens').create(recursive: true);
        await File('${dir.path}/${screen.$3}.png').writeAsBytes(bytes.buffer.asUint8List());
        image.dispose();
      });
      expect(tester.takeException(), isNull);
    });
  }
}
