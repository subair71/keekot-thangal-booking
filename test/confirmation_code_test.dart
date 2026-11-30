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
import 'package:keekot_thangal/features/booking/domain/booking_models.dart';
import 'package:keekot_thangal/features/booking/presentation/confirmation_page.dart';

import 'fixtures.dart';

class _CodeBookings extends FakeBookings {
  String? confirmedCode;
  @override
  Stream<BookingConfiguration> watchConfiguration() => Stream.value(
    const BookingConfiguration(
      openingTime: '07:00',
      closingTime: '19:00',
      slotDurationMinutes: 30,
      bookingWindowDays: 7,
      allowSameDayBooking: true,
      maxVisitorsPerBooking: 6,
      defaultSlotCapacity: 12,
      bookingEnabled: true,
      reminderEnabled: true,
      reminderMinutes: 60,
      environment: 'development',
      requireConfirmationCode: true,
    ),
  );

  @override
  Future<String> confirm(
    String holdId,
    String name,
    String address, {
    String? visitorPhone,
    String? confirmationCode,
  }) async {
    confirmedCode = confirmationCode;
    return 'sample';
  }
}

class _FakeAdmin implements AdminRepository {
  Map<String, dynamic>? savedSettings;
  String? currentCode = 'KEEKOT2026';

  @override
  Future<String?> confirmationCode() async => currentCode;

  @override
  Future<void> updateSettings(Map<String, dynamic> settings) async {
    savedSettings = settings;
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
  testWidgets('visitor must enter admin confirmation code before confirming', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final bookings = _CodeBookings();
    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuth()),
          bookingRepositoryProvider.overrideWithValue(bookings),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: RepaintBoundary(
            key: key,
            child: const Scaffold(
              body: SingleChildScrollView(child: ConfirmationPage()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('confirmation-code')), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Amina Beevi');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Beach Road, Chavakkad, Thrissur',
    );
    await _capture(tester, key, 'confirmation-admin-code');

    await tester.tap(find.text('Confirm booking'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter the confirmation code from the administrator.'),
      findsOneWidget,
    );
    expect(bookings.confirmedCode, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('confirmation-code')),
      'KEEKOT2026',
    );
    await tester.tap(find.text('Confirm booking'));
    await tester.pump();
    expect(bookings.confirmedCode, 'KEEKOT2026');
  });

  testWidgets('admin settings configures requireConfirmationCode and code', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final admin = _FakeAdmin();
    final bookings = _CodeBookings();
    final key = GlobalKey();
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
          theme: AppTheme.light(),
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

    expect(
      find.byKey(const ValueKey('require-confirmation-code-switch')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-confirmation-code')),
      findsOneWidget,
    );
    await _capture(tester, key, 'admin-settings-confirmation-code');

    await tester.enterText(
      find.byKey(const ValueKey('admin-confirmation-code')),
      'NEWCODE99',
    );
    await tester.ensureVisible(find.text('Save default configuration'));
    await tester.tap(find.text('Save default configuration'));
    await tester.pumpAndSettle();

    expect(admin.savedSettings?['requireConfirmationCode'], isTrue);
    expect(admin.savedSettings?['confirmationCode'], 'NEWCODE99');
  });
}
