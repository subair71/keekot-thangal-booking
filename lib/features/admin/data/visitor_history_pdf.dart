import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/pdf/booking_pdf_text.dart';
import '../../../core/utils/visit_clock.dart';
import '../domain/visitor_history_entry.dart';
import 'export_download.dart';

Future<Uint8List> visitorHistoryPdf(
  String phone,
  List<VisitorHistoryEntry> visits,
) async {
  final font = pw.Font.ttf(
    await rootBundle.load('assets/fonts/PlusJakartaSans.ttf'),
  );
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: font, bold: font),
  );
  final text = BookingPdfText();
  const margin = 32.0;
  final width = PdfPageFormat.a4.width - 2 * margin;
  final rows = <pw.Widget>[];
  for (final visit in visits) {
    final name = await text.field(visit.visitorName, size: 13, maxWidth: width);
    rows.add(
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 8),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            name,
            pw.SizedBox(height: 3),
            pw.Text(
              '${VisitClock.dayLabel(visit.date)}  |  ${VisitClock.timeLabel(visit.startTime)} IST  |  ${visit.bookedBy}',
            ),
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
            'Keekkott Sayyid Attakoya Thangal Maqam',
            style: pw.TextStyle(
              fontSize: 17,
              color: PdfColor.fromHex('#123F35'),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Visitor history  |  $phone'),
          pw.Text('Attended visits: ${visits.length}'),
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
