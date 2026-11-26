import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/core/pdf/booking_pdf_asset.dart';
import 'package:keekot_thangal/features/admin/data/booking_export.dart';
import 'package:keekot_thangal/features/booking/domain/booking_models.dart';
import 'package:keekot_thangal/features/my_bookings/data/pass_download.dart';
import 'package:pdf/pdf.dart';

VisitBooking example(
  String day,
  String ref, {
  String name = 'Test Visitor',
  String address = '12 Test Street, Chavakkad',
  String start = '07:00',
  String bookedByRole = 'khadim',
  String bookedByName = 'Test Khadim',
}) => VisitBooking(
  id: ref,
  reference: ref,
  visitorName: name,
  visitorAddress: address,
  phoneMasked: '+91 ••••• 1234',
  visitorPhone: '+919876541234',
  bookedByRole: bookedByRole,
  bookedByName: bookedByName,
  visitDate: day,
  startTime: start,
  endTime: '07:30',
  startAt: 1,
  endAt: 2,
  visitors: 2,
  tokenStart: 3,
  tokenEnd: 4,
  status: 'confirmed',
  qrToken: 'private-token-never-export',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('concurrent and repeat exports share bundled asset bytes', () async {
    for (final asset in BookingPdfAsset.values) {
      final (first, concurrent) = await (asset.load(), asset.load()).wait;
      expect(first.lengthInBytes, greaterThan(0));
      expect(concurrent, same(first));
      expect(await asset.load(), same(first));
    }
  });
  const day = '2030-01-10';
  test(
    'self-booked visitor rows display Visitor (Self) in Booked by column',
    () {
      final selfBooking = example(
        day,
        'KT-SELF',
        bookedByRole: 'visitor',
        bookedByName: '',
      );
      final rows = BookingExport.rows(day, [selfBooking]);
      expect(rows.single[9], 'Visitor (Self)');

      final legacyBooking = example(
        day,
        'KT-LEGACY',
        bookedByRole: '',
        bookedByName: '',
      );
      final legacyRows = BookingExport.rows(day, [legacyBooking]);
      expect(legacyRows.single[9], 'Visitor (Self)');
    },
  );
  test('exports only selected day and never includes QR credentials', () async {
    final bookings = [
      example(day, 'KT-001', name: '=HYPERLINK("test") & <name>'),
      example('2030-01-11', 'OTHER-DAY'),
    ];
    final bytes = BookingExport.excel(day, bookings);
    final archive = ZipDecoder().decodeBytes(bytes);
    final sheet = utf8.decode(
      archive.findFile('xl/worksheets/sheet1.xml')!.content,
    );
    expect(sheet, contains('t="inlineStr"'));
    expect(sheet, contains('=HYPERLINK(&quot;test&quot;) &amp; &lt;name&gt;'));
    expect(sheet, isNot(contains('<f>')));
    expect(sheet, isNot(contains('OTHER-DAY')));
    expect(sheet, isNot(contains('private-token')));
    expect(sheet, contains('12 Test Street'));
    expect(sheet, contains('Token numbers'));
    expect(sheet, contains('Visitor Phone Number'));
    expect(sheet, contains('+919876541234'));
    expect(sheet, contains('Booked by'));
    expect(sheet, contains('Test Khadim (Khadim)'));
    expect(sheet, isNot(contains('+91 ••••• 1234')));
    expect(sheet, contains('autoFilter ref="A1:J2"'));
    expect(sheet, contains('3–4'));
    await Directory('build/export-qa').create(recursive: true);
    await File('build/export-qa/bookings.xlsx').writeAsBytes(bytes);
  });
  test('time frame includes its start, excludes its end and other dates', () {
    final data = [
      example(day, 'BEFORE', start: '06:59'),
      example(day, 'START', start: '07:00'),
      example(day, 'INSIDE', start: '08:59'),
      example(day, 'END', start: '09:00'),
      example('2030-01-11', 'OTHER', start: '08:00'),
    ];
    final rows = BookingExport.rows(
      day,
      data,
      startMinute: 420,
      endMinute: 540,
    );
    expect(rows.map((row) => row[1]), ['INSIDE', 'START']);
    final archive = ZipDecoder().decodeBytes(
      BookingExport.excel(day, data, startMinute: 420, endMinute: 540),
    );
    final sheet = utf8.decode(
      archive.findFile('xl/worksheets/sheet1.xml')!.content,
    );
    expect(sheet, contains('7:00 AM to 9:00 AM'));
    expect(sheet, contains('2 bookings'));
    expect(sheet, isNot(contains('BEFORE')));
    expect(sheet, isNot(contains('OTHER')));
  });
  test('all day includes midnight and final minute; invalid ranges fail', () {
    final data = [
      example(day, 'FIRST', start: '00:00'),
      example(day, 'LAST', start: '23:59'),
    ];
    expect(BookingExport.rows(day, data), hasLength(2));
    expect(
      BookingExport.rows(day, data, startMinute: 420, endMinute: 540),
      isEmpty,
    );
    for (final range in [(420, 420), (540, 420), (-1, 540), (0, 1441)]) {
      expect(
        () => BookingExport.rows(
          day,
          data,
          startMinute: range.$1,
          endMinute: range.$2,
        ),
        throwsArgumentError,
      );
    }
    expect(BookingExport.filePeriod(420, 540), '0700-0900');
    expect(BookingExport.filePeriod(0, 1440), 'all-day');
  });
  test('first PDF download paints distinct Malayalam initial letters', () async {
    Future<List<int>> namePixels(String name) async {
      final report = await BookingExport.pdf(day, [
        example(day, 'KT-N', name: name),
      ]);
      // This booking has one image, the visitor name. Read its colour pixels
      // independently of the searchable text and the PDF transparency mask.
      final object = RegExp(
        r'/Subtype\s*/Image\b[^>]*?/ColorSpace\s*/DeviceRGB\b[^>]*?/Length\s+(\d+)\s*>>\s*stream\r?\n',
      ).firstMatch(latin1.decode(report))!;
      final length = int.parse(object[1]!);
      return zlib.decode(report.sublist(object.end, object.end + length));
    }

    final first = await namePixels('സുഹറ');
    final second = await namePixels('ഷുഹറ');
    // These names have the same length, so missing-glyph boxes look alike.
    expect(first, isNot(equals(second)));
    expect(first, contains(0)); // Black ink.
    expect(first, contains(255)); // White paper.
  });
  test('PDFs shape Malayalam visitor details and staff names', () async {
    final eng = example(day, 'KT-EN');
    int imageCount(Uint8List bytes) =>
        RegExp(r'/Subtype\s*/Image\b').allMatches(latin1.decode(bytes)).length;
    final reportImages = imageCount(await BookingExport.pdf(day, [eng]));
    final passImages = imageCount(await PassDownload.bytes(eng));
    final name = example(day, 'KT-N', name: 'മുഹമ്മദ് ഷൗക്കത്ത്');
    final staff = example(day, 'KT-S', bookedByName: 'Khadim കൃഷ്ണൻ');
    final address = example(
      day,
      'KT-A',
      address: 'ചാവക്കാട് പി.ഒ., തൃശ്ശൂർ ജില്ല, Kerala 680506',
    );
    for (final booking in [name, staff, address]) {
      final report = await BookingExport.pdf(day, [booking]);
      expect(imageCount(report), greaterThan(reportImages));
    }
    for (final booking in [name, staff]) {
      final pass = await PassDownload.bytes(booking);
      expect(imageCount(pass), greaterThan(passImages));
    }
  });
  test('PDF uses A4 portrait for empty and multi-page exports', () async {
    final empty = await BookingExport.pdf(day, []);
    expect(String.fromCharCodes(empty.take(4)), '%PDF');
    final data = List.generate(80, (i) => example(day, 'KT-$i'));
    final bytes = await BookingExport.pdf(day, data);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    for (final document in [empty, bytes]) {
      final boxes = RegExp(
        r'/MediaBox\s*\[0\s+0\s+([\d.]+)\s+([\d.]+)\]',
      ).allMatches(latin1.decode(document));
      expect(boxes.length, document == empty ? 1 : greaterThan(1));
      for (final box in boxes) {
        expect(double.parse(box[1]!), closeTo(PdfPageFormat.a4.width, .01));
        expect(double.parse(box[2]!), closeTo(PdfPageFormat.a4.height, .01));
      }
    }
    await Directory('build/export-qa').create(recursive: true);
    await File('build/export-qa/bookings.pdf').writeAsBytes(bytes);
  });
}
