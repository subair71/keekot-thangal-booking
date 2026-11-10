import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/visit_clock.dart';
import '../../booking/domain/booking_models.dart';

class BookingExport {
  static const headers = [
    'Visit date (IST)',
    'Booking reference',
    'Visitor name',
    'Address',
    'Visitor Phone Number',
    'Time slot (IST)',
    'Visitors',
    'Status',
    'Token numbers',
    'Booked by',
  ];

  static void validatePeriod(int startMinute, int endMinute) {
    if (startMinute < 0 || endMinute > 1440 || startMinute >= endMinute) {
      throw ArgumentError('End time must be after start time within one day.');
    }
  }

  static String minuteValue(int minute) =>
      '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

  static String filePeriod(int startMinute, int endMinute) =>
      startMinute == 0 && endMinute == 1440
      ? 'all-day'
      : '${minuteValue(startMinute).replaceAll(':', '')}-${minuteValue(endMinute).replaceAll(':', '')}';

  static String periodLabel(int startMinute, int endMinute) =>
      startMinute == 0 && endMinute == 1440
      ? 'All day'
      : '${VisitClock.timeLabel(minuteValue(startMinute))} to ${endMinute == 1440 ? 'midnight' : VisitClock.timeLabel(minuteValue(endMinute))} (booking start time; end exclusive)';

  static List<List<String>> rows(
    String day,
    List<VisitBooking> bookings, {
    int startMinute = 0,
    int endMinute = 1440,
  }) => _selectedBookings(day, bookings, startMinute, endMinute)
      .map(
        (b) => [
          b.visitDate,
          b.reference,
          b.visitorName,
          b.visitorAddress,
          b.visitorPhoneDisplay,
          '${b.startTime} - ${b.endTime}',
          '${b.visitors}',
          b.status,
          b.tokenLabel,
          b.bookedByDisplay,
        ],
      )
      .toList();

  static List<VisitBooking> _selectedBookings(
    String day,
    List<VisitBooking> bookings,
    int startMinute,
    int endMinute,
  ) {
    validatePeriod(startMinute, endMinute);
    final selected =
        bookings.where((b) {
          if (b.visitDate != day) return false;
          final parts = b.startTime.split(':');
          final minute = int.parse(parts[0]) * 60 + int.parse(parts[1]);
          return minute >= startMinute && minute < endMinute;
        }).toList()..sort((a, b) {
          final time = a.startAt.compareTo(b.startAt);
          if (time != 0) return time;
          final token = (a.tokenStart ?? 2147483647).compareTo(
            b.tokenStart ?? 2147483647,
          );
          return token == 0 ? a.reference.compareTo(b.reference) : token;
        });
    return selected;
  }

  static String xml(String value) => value
      .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '')
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static Uint8List excel(
    String day,
    List<VisitBooking> bookings, {
    int startMinute = 0,
    int endMinute = 1440,
  }) {
    final data = [
      headers,
      ...rows(day, bookings, startMinute: startMinute, endMinute: endMinute),
    ];
    final sheet = StringBuffer(
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews><cols><col min="1" max="1" width="18" customWidth="1"/><col min="2" max="2" width="34" customWidth="1"/><col min="3" max="3" width="28" customWidth="1"/><col min="4" max="4" width="48" customWidth="1"/><col min="5" max="6" width="24" customWidth="1"/><col min="7" max="9" width="16" customWidth="1"/><col min="10" max="10" width="28" customWidth="1"/></cols><sheetData>''',
    );
    for (var r = 0; r < data.length; r++) {
      sheet.write('<row r="${r + 1}">');
      for (var c = 0; c < headers.length; c++) {
        final ref = '${String.fromCharCode(65 + c)}${r + 1}';
        if (r > 0 && c == 6) {
          sheet.write('<c r="$ref" s="0"><v>${data[r][c]}</v></c>');
        } else {
          // Inline strings prevent spreadsheet formula execution in visitor input.
          sheet.write(
            '<c r="$ref" s="${r == 0 ? 1 : 0}" t="inlineStr"><is><t xml:space="preserve">${xml(data[r][c])}</t></is></c>',
          );
        }
      }
      sheet.write('</row>');
    }
    final summary =
        '$day | ${periodLabel(startMinute, endMinute)} | India Standard Time | ${data.length - 1} bookings | All statuses';
    sheet.write(
      '<row r="${data.length + 2}"><c r="A${data.length + 2}" t="inlineStr"><is><t>${xml(summary)}</t></is></c></row>',
    );
    sheet.write(
      '</sheetData><autoFilter ref="A1:J${data.length}"/></worksheet>',
    );
    final files = <String, String>{
      '[Content_Types].xml':
          '''<?xml version="1.0" encoding="UTF-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/></Types>''',
      '_rels/.rels':
          '''<?xml version="1.0"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>''',
      'xl/workbook.xml':
          '''<?xml version="1.0"?><workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="Bookings $day" sheetId="1" r:id="rId1"/></sheets></workbook>''',
      'xl/_rels/workbook.xml.rels':
          '''<?xml version="1.0"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>''',
      'xl/styles.xml':
          '''<?xml version="1.0"?><styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font></fonts><fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill><fill><patternFill patternType="solid"><fgColor rgb="FF123F35"/><bgColor indexed="64"/></patternFill></fill></fills><borders count="1"><border/></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0" applyAlignment="1"><alignment vertical="top" wrapText="1"/></xf><xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1" applyAlignment="1"><alignment vertical="top" wrapText="1"/></xf></cellXfs></styleSheet>''',
      'xl/worksheets/sheet1.xml': sheet.toString(),
    };
    final archive = Archive();
    for (final entry in files.entries) {
      final bytes = utf8.encode(entry.value);
      archive.addFile(ArchiveFile(entry.key, bytes.length, bytes));
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  static Future<Uint8List> pdf(
    String day,
    List<VisitBooking> bookings, {
    int startMinute = 0,
    int endMinute = 1440,
  }) async {
    final selected = _selectedBookings(day, bookings, startMinute, endMinute);
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/PlusJakartaSans.ttf'),
    );
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: font),
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        maxPages: 1000,
        header: (_) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 16),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Keekkott Sayyid Attakoya Thangal Maqam',
                style: pw.TextStyle(
                  fontSize: 17,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#123F35'),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text(
                'Daily bookings | ${VisitClock.dayLabel(day)}',
                style: const pw.TextStyle(fontSize: 14),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                '${periodLabel(startMinute, endMinute)} | India Standard Time (IST)',
                style: const pw.TextStyle(fontSize: 11),
              ),
              pw.Text(
                '${selected.length} bookings | All statuses',
                style: const pw.TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
        footer: _pdfFooter,
        build: (_) => [
          if (selected.isEmpty)
            pw.Text(
              'No bookings for the selected date and time frame.',
              style: const pw.TextStyle(fontSize: 12),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(
                color: PdfColor.fromHex('#DAD8CD'),
                width: .5,
              ),
              defaultVerticalAlignment: pw.TableCellVerticalAlignment.top,
              columnWidths: const {
                0: pw.FlexColumnWidth(4.5),
                1: pw.FlexColumnWidth(2.2),
                2: pw.FixedColumnWidth(49),
                3: pw.FlexColumnWidth(1.8),
              },
              children: [
                pw.TableRow(
                  repeat: true,
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#123F35'),
                  ),
                  children: [
                    for (final label in [
                      'Visitor / booking',
                      'Visit (IST)',
                      'Status',
                      'Booked by',
                    ])
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        child: pw.Text(
                          label,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
                for (var i = 0; i < selected.length; i++)
                  _pdfBookingRow(selected[i], shaded: i.isOdd),
              ],
            ),
        ],
      ),
    );
    return doc.save();
  }

  static const _pdfStatuses = {
    'confirmed': ('C', 'Confirmed'),
    'cancelled': ('X', 'Cancelled'),
    'completed': ('A', 'Attended'),
    'noShow': ('N', 'No-show'),
    'expired': ('E', 'Expired'),
  };
  static const _pdfRoles = {
    'admin': ('A', 'Admin'),
    'khadim': ('K', 'Khadim'),
    'visitor': ('V', 'Visitor'),
  };

  static pw.Widget _pdfFooter(pw.Context context) => pw.Container(
    margin: const pw.EdgeInsets.only(top: 12),
    padding: const pw.EdgeInsets.only(top: 8),
    decoration: pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: PdfColor.fromHex('#DAD8CD'))),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Status: ${_pdfStatuses.values.map((entry) => '${entry.$1} = ${entry.$2}').join(' | ')}',
          style: const pw.TextStyle(fontSize: 10),
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Booked by: ${_pdfRoles.values.map((entry) => '${entry.$1} = ${entry.$2}').join(' | ')}',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ),
      ],
    ),
  );

  static pw.TableRow _pdfBookingRow(
    VisitBooking booking, {
    required bool shaded,
  }) {
    pw.Text text(String value, {double size = 11.5}) =>
        pw.Text(value, style: pw.TextStyle(fontSize: size));
    pw.Widget cell(List<pw.Widget> children) => pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) pw.SizedBox(height: 4),
            children[i],
          ],
        ],
      ),
    );
    // As in bookedByDisplay, older records without a staff role are self-booked.
    final role = _pdfRoles[booking.bookedByRole] ?? _pdfRoles['visitor']!;
    return pw.TableRow(
      decoration: shaded
          ? pw.BoxDecoration(color: PdfColor.fromHex('#F5F4EF'))
          : null,
      children: [
        cell([
          text(booking.visitorName, size: 13),
          text(booking.visitorPhoneDisplay),
          if (booking.visitorAddress.isNotEmpty) text(booking.visitorAddress),
          text(booking.reference, size: 10.5),
        ]),
        cell([
          text(
            '${VisitClock.timeLabel(booking.startTime)} -\n${VisitClock.timeLabel(booking.endTime)}',
            size: 12,
          ),
          text(
            '${booking.visitors} ${booking.visitors == 1 ? 'visitor' : 'visitors'}',
          ),
          text('Token: ${booking.tokenLabel.replaceAll('–', '-')}'),
        ]),
        cell([
          text(_pdfStatuses[booking.status]?.$1 ?? booking.status, size: 13),
        ]),
        cell([
          text(role.$1, size: 13),
          if (booking.bookedByName.isNotEmpty)
            text(booking.bookedByName)
          else if (role.$1 == 'V')
            text('Self'),
        ]),
      ],
    );
  }
}
