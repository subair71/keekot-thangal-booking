import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../app/app_brand.dart';
import '../../../core/pdf/booking_pdf_asset.dart';
import '../../../core/pdf/booking_pdf_text.dart';
import '../../booking/domain/booking_models.dart';

class PassDownload {
  static Future<Uint8List> bytes(VisitBooking booking) async {
    final (bodyBytes, headingBytes, asset) = await (
      BookingPdfAsset.bodyFont.load(),
      BookingPdfAsset.headingFont.load(),
      BookingPdfAsset.emblem.load(),
    ).wait;
    final font = pw.Font.ttf(bodyBytes);
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: font),
    );
    const margin = 44.0;
    final width = PdfPageFormat.a4.width - 2 * margin;
    final ink = PdfColor.fromHex('#1B5948');
    final serif = pw.Font.ttf(headingBytes);
    final emblem = pw.MemoryImage(
      asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes),
    );
    final text = BookingPdfText();
    final rows = <pw.Widget>[];
    for (final (label, value) in booking.printableFields) {
      final rendered = await text.field(value, size: 13, maxWidth: width * .6);
      rows.add(
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 9),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300)),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                flex: 2,
                child: pw.Text(label, style: const pw.TextStyle(fontSize: 11)),
              ),
              pw.Expanded(
                flex: 3,
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: rendered,
                ),
              ),
            ],
          ),
        ),
      );
    }
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(margin),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Align(
              alignment: pw.Alignment.centerLeft,
              child: pw.Image(emblem, width: 44, height: 44),
            ),
            pw.SizedBox(height: 12),
            pw.Text(
              AppBrand.name,
              style: pw.TextStyle(fontSize: 10, color: ink, letterSpacing: 1.1),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              'Visitor entry pass',
              style: pw.TextStyle(font: serif, fontSize: 29, color: ink),
            ),
            pw.Text(
              'Chavakkad, Kerala  |  ${booking.status.toUpperCase()}',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Divider(color: ink),
            ...rows,
            if (booking.upcoming && booking.qrToken.isNotEmpty) ...[
              pw.SizedBox(height: 18),
              pw.Center(
                child: pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: booking.qrToken,
                  width: 120,
                  height: 120,
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Text(
                'Show this pass to entry staff. Keep this QR private.',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
            pw.SizedBox(height: 12),
            pw.Text(
              'Valid for the scheduled date and time. Entry staff verify the current booking status on arrival.',
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 9),
            ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static Future<void> download(VisitBooking booking) async => Printing.sharePdf(
    bytes: await bytes(booking),
    filename: '${booking.reference}.pdf',
  );
}
