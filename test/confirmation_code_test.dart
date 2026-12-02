import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';
import 'package:keekot_thangal/features/admin/domain/admin_repository.dart';
import 'package:keekot_thangal/features/admin/presentation/admin_settings_page.dart';
import 'package:keekot_thangal/features/authentication/domain/auth_repository.dart';
import 'package:keekot_thangal/features/booking/presentation/booking_passcode_gate.dart';
import 'navigation_helpers.dart';

import 'fixtures.dart';

class _FakeAdmin implements AdminRepository {
  String? savedPasscode;
  @override
  Future<SavedBookingPasscode?> getDailyPasscode() async =>
      savedPasscode == null
      ? null
      : (passcode: savedPasscode, validFor: const Duration(hours: 1));
  @override
  Future<void> setDailyPasscode(String passcode) async {
    savedPasscode = passcode;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_QA')) return;
  await tester.pumpAndSettle();
  final boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory('build/qa').create(recursive: true);
    await File('build/qa/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets('visitor must verify the daily code before choosing a slot', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final bookings = FakeBookings();
    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuth()),
          bookingRepositoryProvider.overrideWithValue(bookings),
        ],
        child: MaterialApp(
          theme: buildTheme(),
          home: RepaintBoundary(
            key: key,
            child: const Scaffold(
              body: BookingPasscodeGate(child: Text('Visit slots')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    const field = ValueKey('visitor-booking-passcode');
    expect(find.byKey(field), findsOneWidget);
    expect(find.text('Visit slots'), findsNothing);
    await _capture(tester, key, 'visitor-daily-passcode');
    await tester.enterText(find.byKey(field), 'WRONG');
    await tester.tap(find.byKey(const ValueKey('verify-booking-passcode')));
    await tester.pumpAndSettle();
    expect(find.text('Visit slots'), findsNothing);
    await enterBookingPasscode(tester);
    expect(find.text('Visit slots'), findsOneWidget);
    await tester.pump(const Duration(hours: 1));
    await tester.pumpAndSettle();
    expect(find.byKey(field), findsOneWidget);
    expect(find.text('Visit slots'), findsNothing);
  });

  testWidgets(
    'administrator sees the saved daily passcode after leaving and reopening Settings',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final admin = _FakeAdmin();
      final bookings = FakeBookings();
      final key = GlobalKey();
      Future<void> openSettings() async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(
                FakeAuth(
                  user: const AppUser('admin', '+919999999999', admin: true),
                ),
              ),
              bookingRepositoryProvider.overrideWithValue(bookings),
              adminRepositoryProvider.overrideWithValue(admin),
            ],
            child: MaterialApp(
              theme: buildTheme(),
              home: RepaintBoundary(
                key: key,
                child: const Scaffold(
                  body: SingleChildScrollView(child: AdminSettings()),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await openSettings();
      expect(find.text('No passcode set for today.'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('require-confirmation-code-switch')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('admin-confirmation-code')),
        findsOneWidget,
      );
      await _capture(tester, key, 'admin-settings-confirmation-code');

      await tester.enterText(
        find.byKey(const ValueKey('admin-confirmation-code')),
        '00Ab99',
      );
      await tester.ensureVisible(find.text('Save today’s passcode'));
      await tester.tap(find.text('Save today’s passcode'));
      await tester.pumpAndSettle();

      expect(admin.savedPasscode, '00Ab99');
      expect(find.text('00Ab99'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await openSettings();
      expect(find.text('Current booking passcode'), findsOneWidget);
      expect(find.text('00Ab99'), findsOneWidget);

      // Reload from the repository when the day rolls over while Settings is open.
      admin.savedPasscode = null;
      await tester.pump(const Duration(hours: 1));
      await tester.pumpAndSettle();
      expect(find.text('00Ab99'), findsNothing);
      expect(find.text('No passcode set for today.'), findsOneWidget);
    },
  );
}
