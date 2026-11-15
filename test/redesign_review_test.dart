import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:keekot_thangal/features/assignments/assignment_pages.dart';
import 'package:keekot_thangal/features/authentication/domain/auth_repository.dart';
import 'package:keekot_thangal/core/widgets/sanctuary_navigation_drawer.dart';
import 'mobile_route_audit_test.dart' show auditApp;
import 'assignment_preview_test.dart' show DemoAssignments;
import 'widget_test.dart' show capturePage;

const reviewRoutes = [
  '/',
  '/login',
  '/admin/login',
  '/khadim/login',
  '/book',
  '/book/confirmation',
  '/book/success/sample',
  '/my-bookings',
  '/booking/sample',
  '/pass/sample',
  '/information',
  '/contact',
  '/notifications',
  '/admin',
  '/admin/bookings',
  '/admin/slots',
  '/admin/notices',
  '/admin/settings',
  '/admin/gate',
  '/admin/khadims',
  '/admin/assignments',
  '/admin/availability',
  '/khadim',
  '/khadim/availability',
  '/access-denied',
  '/missing-page',
];
void main() {
  setUpAll(() async {
    await initializeDateFormatting();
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
  for (final width in [
    320.0,
    375.0,
    390.0,
    430.0,
    768.0,
    1024.0,
    1440.0,
    1920.0,
  ]) {
    for (final route in reviewRoutes) {
      testWidgets('redesign review $route at $width', (tester) async {
        final staff = route.startsWith('/admin') || route.startsWith('/khadim');
        await auditApp(
          tester,
          route,
          width: width,
          userOverride: staff || route == '/login'
              ? null
              : const AppUser('visitor', '+919999999999'),
        );
        expect(tester.takeException(), isNull);
        final name =
            '${route == '/' ? 'home' : route.substring(1).replaceAll('/', '-')}_${width.toInt()}';
        if (width == 390 || width == 1440) {
          await capturePage(tester, 'final_$name');
        }
        final scrollables = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        // Staff sidebars have independent scrolling; inspect every vertical viewport.
        var viewport = 0;
        for (final element in scrollables.evaluate().toList()) {
          viewport++;
          final state = (element as StatefulElement).state as ScrollableState;
          if (!state.mounted || !state.position.hasContentDimensions) continue;
          final end = state.position.maxScrollExtent;
          for (double offset = 600; offset < end + 600; offset += 600) {
            state.position.jumpTo(offset.clamp(0, end));
            await tester.pump();
            expect(tester.takeException(), isNull);
            if (width == 390 || width == 1440) {
              await capturePage(
                tester,
                'final_${name}_scroll${viewport}_${offset.toInt()}',
              );
            }
          }
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
    }
  }
  for (final width in [390.0, 1440.0]) {
    for (final state in [
      'navigation',
      'otp',
      'export',
      'add-khadim',
      'edit-khadim',
      'delete-khadim',
      'assign',
      'reassign',
      'cancel',
    ]) {
      testWidgets('redesign dialog $state at $width', (tester) async {
        await auditApp(tester, switch (state) {
          'otp' => '/login',
          'export' => '/admin/bookings',
          'add-khadim' || 'edit-khadim' || 'delete-khadim' => '/admin/khadims',
          'assign' || 'reassign' => '/admin/assignments',
          'cancel' => '/my-bookings',
          _ => '/',
        }, width: width);
        if (state == 'navigation') {
          await tester.tap(find.byType(SanctuaryMenuButton));
        }
        if (state == 'otp') {
          await tester.enterText(find.byType(TextField).first, '+919999999999');
          await tester.ensureVisible(find.byType(CheckboxListTile));
          await tester.tap(find.byType(CheckboxListTile));
          await tester.ensureVisible(find.text('Send verification code'));
          await tester.tap(find.text('Send verification code'));
        }
        if (state == 'export') {
          await tester.tap(find.byKey(const ValueKey('booking-export')));
        }
        if (state == 'add-khadim') await tester.tap(find.text('Add Khadim'));
        if (state == 'edit-khadim' || state == 'delete-khadim') {
          final action = find.text(
            state == 'edit-khadim' ? 'Edit Khadim' : 'Delete',
          );
          await tester.ensureVisible(action);
          await tester.tap(action);
        }
        if (state == 'assign' || state == 'reassign') {
          final context = tester.element(find.byType(Scaffold).first);
          showDialog<void>(
            context: context,
            builder: (_) => AssignDialog(
              booking: DemoAssignments().visits[state == 'assign' ? 0 : 1],
            ),
          );
        }
        if (state == 'cancel') {
          await tester.ensureVisible(find.text('Cancel booking'));
          await tester.tap(find.text('Cancel booking'));
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await capturePage(tester, 'final_${state}_${width.toInt()}');
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
    }
  }
}
