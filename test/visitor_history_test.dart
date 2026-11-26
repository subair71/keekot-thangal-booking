import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/features/admin/data/visitor_history_pdf.dart';
import 'package:keekot_thangal/features/admin/domain/visitor_history_entry.dart';

import 'mobile_route_audit_test.dart' show AuditAdmin, auditApp;

class _HistoryAdmin extends AuditAdmin {
  final requests = <String, Completer<List<VisitorHistoryEntry>>>{};
  @override
  Future<List<VisitorHistoryEntry>> visitorHistory(String visitorPhone) {
    final request = Completer<List<VisitorHistoryEntry>>();
    requests[visitorPhone] = request;
    return request.future;
  }
}

VisitorHistoryEntry visit(String id, String date, String time, String status) =>
    VisitorHistoryEntry.fromBooking(id, {
      'visitDate': date,
      'startTime': time,
      'visitorName': 'ആമിന',
      'status': status,
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadDeferredRouteLibraries);

  final visits = [
    visit('a', '2026-11-18', '10:30', 'confirmed'),
    visit('b', '2026-11-18', '09:15', 'cancelled'),
    visit('c', '2026-08-22', '11:00', 'completed'),
  ];

  test(
    'sorts visit dates and slots newest first and shows the recorded booking status',
    () {
      expect(
        visits.reversed.toList()..sort(VisitorHistoryEntry.newestFirst),
        visits,
      );
      expect(visits.map((v) => v.statusLabel), [
        'Confirmed',
        'Cancelled',
        'Visited',
      ]);
    },
  );

  test('retains missed, expired and unrecognised booking states', () {
    for (final entry in {
      'noShow': 'No-show',
      'expired': 'Expired',
      'booked': 'Booked',
      'pending': 'pending',
      '': 'Status unavailable',
    }.entries) {
      expect(
        visit('old', '2020-01-01', '09:00', entry.key).statusLabel,
        entry.value,
      );
    }
  });

  testWidgets(
    'only the latest submitted number can display or export its visits',
    (tester) async {
      final admin = _HistoryAdmin();
      await auditApp(
        tester,
        '/admin/visitor-history',
        width: 390,
        admin: admin,
      );
      final field = find.byType(TextFormField);
      final download = find.text('Download history PDF');
      final search = find.text('Find bookings');
      await tester.enterText(field, '123');
      await tester.tap(search);
      await tester.pump();
      expect(admin.requests, isEmpty);
      await tester.enterText(field, '98765 43210');
      await tester.tap(search);
      await tester.pump();
      final first = admin.requests['+919876543210']!;
      await tester.enterText(field, '+971 (50) 123-4567');
      await tester.pump();
      await tester.tap(search);
      await tester.pump();
      final second = admin.requests['+971501234567']!;
      second.complete(visits);
      await tester.pumpAndSettle();
      first.complete([]);
      await tester.pumpAndSettle();
      expect(find.text('3 bookings'), findsOneWidget);
      for (final status in ['Confirmed', 'Cancelled', 'Visited']) {
        expect(find.text(status), findsOneWidget);
      }
      expect(download, findsOneWidget);
      await tester.enterText(field, '98765 43211');
      await tester.pump();
      expect(download, findsNothing);
      expect(find.text('3 bookings'), findsNothing);
      await tester.tap(search);
      await tester.pump();
      admin.requests['+919876543211']!.complete([]);
      await tester.pumpAndSettle();
      expect(find.text('No bookings found for this number.'), findsOneWidget);
      expect(download, findsNothing);
      // Flutter announces validation errors to VoiceOver after a one-second delay.
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('download hands the selected history PDF to the device', (
    tester,
  ) async {
    final admin = _HistoryAdmin();
    const channel = MethodChannel('net.nfet.printing');
    final shared = Completer<MethodCall>();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      shared.complete(call);
      return 1;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await auditApp(tester, '/admin/visitor-history', admin: admin);
    await tester.enterText(find.byType(TextFormField), '98765 43210');
    await tester.tap(find.text('Find bookings'));
    await tester.pump();
    admin.requests.values.single.complete([
      const VisitorHistoryEntry(
        id: 'one',
        date: '2026-11-18',
        startTime: '10:30',
        visitorName: 'Amina K.',
        status: 'confirmed',
      ),
    ]);
    await tester.pumpAndSettle();
    final download = find.text('Download history PDF');
    await tester.ensureVisible(download);
    await tester.tap(download);
    await tester.pumpAndSettle();
    expect(find.text('Document contents'), findsOneWidget);
    await tester.ensureVisible(download);
    await tester.tap(download);
    // The button uses widget frames, while PDF serialization runs in a real isolate.
    final elapsed = Stopwatch()..start();
    while (!shared.isCompleted &&
        elapsed.elapsed < const Duration(seconds: 10)) {
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
    }
    await tester.pumpAndSettle();
    expect(shared.isCompleted, isTrue);
    final share = await shared.future;
    expect(share.method, 'sharePdf');
    expect(share.arguments['name'], 'keekkott-visitor-history-3210.pdf');
    expect(
      latin1.decode(share.arguments['doc'] as Uint8List),
      startsWith('%PDF'),
    );
  });

  test('multi-page visitor PDF renders Malayalam names', () async {
    final bytes = await visitorHistoryPdf(
      '+919876543210',
      List.generate(60, (index) => visits[index % visits.length]),
    );
    final document = latin1.decode(bytes);
    expect(document, startsWith('%PDF'));
    expect(document, contains(RegExp(r'/Subtype\s*/Image\b')));
    expect(
      RegExp(r'/Type\s*/Page\b').allMatches(document).length,
      greaterThan(1),
    );
  });
}
