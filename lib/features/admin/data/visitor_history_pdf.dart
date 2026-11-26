import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../app/app_brand.dart';
import '../../../core/pdf/booking_pdf_asset.dart';
import '../../../core/pdf/booking_pdf_text.dart';
import '../../../core/utils/visit_clock.dart';
import '../domain/visitor_history_entry.dart';
import 'export_download.dart';

Future<Uint8List> visitorHistoryPdf(
  String phone,
  List<VisitorHistoryEntry> visits,
) async {
  final (bodyBytes, headingBytes) = await (
    BookingPdfAsset.bodyFont.load(),
    BookingPdfAsset.headingFont.load(),
  ).wait;
  final font = pw.Font.ttf(bodyBytes);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: font, bold: font),
  );
  final text = BookingPdfText();
  final serif = pw.Font.ttf(headingBytes);
  const margin = 40.0;
  final width = PdfPageFormat.a4.width - 2 * margin;
  final rows = <pw.Widget>[];
  for (final visit in visits) {
    final name = await text.field(
      visit.visitorName,
      size: 13,
      maxWidth: width * .72,
    );
    rows.add(
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 8),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300)),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '${VisitClock.dayLabel(visit.date)}  ·  ${VisitClock.timeLabel(visit.startTime)} IST',
                  ),
                  pw.SizedBox(height: 3),
                  name,
                  if (visit.reference.isNotEmpty)
                    pw.Text(
                      visit.reference,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                ],
              ),
            ),
            pw.Text(visit.statusLabel, style: const pw.TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(margin),
      maxPages: 1000,
      header: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            AppBrand.name,
            style: pw.TextStyle(
              fontSize: 10,
              letterSpacing: 1.2,
              color: PdfColor.fromHex('#273C50'),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Visitor history',
            style: pw.TextStyle(
              font: serif,
              fontSize: 26,
              color: PdfColor.fromHex('#273C50'),
            ),
          ),
          pw.Text(
            'Visitor phone · $phone',
            style: const pw.TextStyle(fontSize: 11),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'Bookings: ${visits.length} · India Standard Time',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 10),
        ],
      ),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}'),
      ),
      build: (_) => rows,
    ),
  );
  return document.save();
}

Future<void> saveHistoryPdf(Uint8List bytes, String filename) async {
  if (kIsWeb) {
    await downloadExport(bytes, filename, 'application/pdf');
  } else {
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }
}
