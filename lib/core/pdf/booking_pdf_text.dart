import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// The PDF writer maps individual characters to glyphs. Flutter also applies
/// the Malayalam font's substitutions and positions its vowel signs.
class BookingPdfText {
  static final _malayalam = RegExp(r'[\u0D00-\u0D7F]');
  static const _scale = 4.0;

  late final _font = rootBundle
      .load('assets/fonts/NotoSansMalayalam.ttf')
      .then(pw.Font.ttf);
  final _images = <(String, double, double), pw.MemoryImage>{};

  Future<pw.Widget> field(
    String value, {
    required double size,
    required double maxWidth,
  }) async {
    if (!_malayalam.hasMatch(value)) {
      return pw.Text(value, style: pw.TextStyle(fontSize: size));
    }
    final key = (value, size, maxWidth);
    final image = _images[key] ??= await _shape(value, size, maxWidth);
    final font = await _font;
    final searchable = value.replaceAll(RegExp(r'[\r\n]+'), ' ');
    return pw.Builder(
      builder: (context) => pw.CustomPaint(
        child: pw.Image(
          image,
          width: math.min(maxWidth, image.width! / _scale),
          height: image.height! / _scale,
        ),
        // A single text run retains word spaces for copying and searching.
        foregroundPainter: (canvas, box) {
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
  ) async {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Noto Sans Malayalam',
          fontFamilyFallback: const ['Plus Jakarta Sans'],
          fontSize: size,
          color: const ui.Color(0xFF000000),
        ),
      ),
      textDirection: ui.TextDirection.ltr,
      textWidthBasis: TextWidthBasis.longestLine,
    );
    try {
      painter.layout(maxWidth: maxWidth);
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder)..scale(_scale);
      painter.paint(canvas, ui.Offset.zero);
      final picture = recorder.endRecording();
      try {
        final image = await picture.toImage(
          math.max(1, (painter.width * _scale).ceil()),
          (painter.height * _scale).ceil(),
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
