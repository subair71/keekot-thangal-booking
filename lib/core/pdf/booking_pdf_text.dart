import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../app/theme/sanctuary_tokens.dart';

/// The PDF writer maps individual characters to glyphs. Flutter also applies
/// the Malayalam font's substitutions and positions its vowel signs.
class BookingPdfText {
  static final _malayalam = RegExp(r'[\u0D00-\u0D7F]');
  static const _scale = 4.0;
  static const _family = 'Booking PDF Malayalam';
  static Future<ByteData>? _registeredFont;

  late final _font = (_registeredFont ??= _registerFont()).then(pw.Font.ttf);
  final _images = <(String, double, double, PdfColor), pw.MemoryImage>{};

  static Future<ByteData> _registerFont() async {
    try {
      final bytes = rootBundle.load('assets/fonts/NotoSansMalayalam.ttf');
      await (FontLoader(_family)..addFont(bytes)).load();
      return await bytes;
    } catch (_) {
      _registeredFont = null;
      rethrow;
    }
  }

  Future<pw.Widget> field(
    String value, {
    required double size,
    required double maxWidth,
    PdfColor background = PdfColors.white,
  }) async {
    if (!_malayalam.hasMatch(value)) {
      return pw.Text(value, style: pw.TextStyle(fontSize: size));
    }
    final font = await _font;
    final key = (value, size, maxWidth, background);
    final image = _images[key] ??= await _shape(
      value,
      size,
      maxWidth,
      background,
    );
    final searchable = value.replaceAll(RegExp(r'[\r\n]+'), ' ');
    return pw.Builder(
      builder: (context) => pw.CustomPaint(
        child: pw.Image(
          image,
          width: math.min(maxWidth, image.width! / _scale),
          height: image.height! / _scale,
        ),
        // A single text run retains word spaces for copying and searching.
        painter: (canvas, box) {
          final pdfFont = font.getFont(context);
          final advance = pdfFont.stringMetrics(searchable).advanceWidth;
          final fontSize = advance > 0 ? math.min(size, box.x / advance) : size;
          canvas.drawString(
            pdfFont,
            fontSize,
            searchable,
            0,
            box.y - pdfFont.ascent * fontSize,
            mode: PdfTextRenderingMode.invisible,
          );
        },
      ),
    );
  }

  static Future<pw.MemoryImage> _shape(
    String value,
    double size,
    double maxWidth,
    PdfColor background,
  ) async {
    final pixelSize = size * _scale;
    // Vowel signs can extend beyond the advance of the first or last glyph.
    final inset = (pixelSize * .15).ceilToDouble();
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: _family,
          fontFamilyFallback: const [AppFonts.body],
          fontSize: pixelSize,
          color: const ui.Color(0xFF000000),
        ),
      ),
      textDirection: ui.TextDirection.ltr,
      locale: const ui.Locale('ml'),
      textWidthBasis: TextWidthBasis.longestLine,
    );
    try {
      painter.layout(maxWidth: maxWidth * _scale - 2 * inset);
      final recorder = ui.PictureRecorder();
      // Keep the strokes in the colour image so they remain legible even
      // when a PDF viewer drops its transparency mask.
      final canvas = ui.Canvas(recorder)
        ..drawColor(ui.Color(background.toInt()), ui.BlendMode.src);
      painter.paint(canvas, ui.Offset(inset, inset));
      final picture = recorder.endRecording();
      try {
        final image = await picture.toImage(
          (painter.width + 2 * inset).ceil(),
          (painter.height + 2 * inset).ceil(),
        );
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          return pw.MemoryImage(
            bytes!.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      } finally {
        picture.dispose();
      }
    } finally {
      painter.dispose();
    }
  }
}
