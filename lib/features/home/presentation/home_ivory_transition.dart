import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';

/// Joins the photographic hero to the ivory home content without a hard seam.
/// The waves and subtle foliage are decoration only, never scroll targets.
class HomeIvoryTransition extends StatelessWidget {
  const HomeIvoryTransition({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(
      key: ValueKey('home-ivory-blend'),
      width: double.infinity,
      height: 48,
      child: CustomPaint(painter: _HomeIvoryPainter()),
    ),
  );
}

class _HomeIvoryPainter extends CustomPainter {
  const _HomeIvoryPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0A5B3F),
            Color(0xFF3F8D64),
            Color(0xFFC6E0C3),
            HomeColors.page,
          ],
          stops: [0, .23, .67, 1],
        ).createShader(bounds),
    );

    final softWave = Path()
      ..moveTo(0, size.height * .74)
      ..cubicTo(
        size.width * .18,
        size.height * .39,
        size.width * .33,
        size.height * .61,
        size.width * .52,
        size.height * .78,
      )
      ..cubicTo(
        size.width * .72,
        size.height * .98,
        size.width * .85,
        size.height * .48,
        size.width,
        size.height * .70,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(softWave, Paint()..color = const Color(0xB4F8FAF6));

    final mintWave = Path()
      ..moveTo(0, size.height * .87)
      ..quadraticBezierTo(
        size.width * .30,
        size.height * .65,
        size.width * .52,
        size.height * .86,
      )
      ..quadraticBezierTo(
        size.width * .82,
        size.height * .97,
        size.width,
        size.height * .81,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(mintWave, Paint()..color = const Color(0x66E5F2E3));

    final stem = Paint()
      ..color = const Color(0x9579A97D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final leaf = Paint()..color = const Color(0x9776B286);
    for (var edge = 0; edge < 2; edge++) {
      canvas.save();
      if (edge == 1) {
        canvas.translate(size.width, 0);
        canvas.scale(-1, 1);
      }
      // Scale the leaves with the transition so they never spill over the card.
      canvas.scale(1, size.height / 84);
      final branch = Path()
        ..moveTo(0, 10)
        ..cubicTo(18, 20, 16, 51, 4, 69);
      canvas.drawPath(branch, stem);
      for (var i = 0; i < 4; i++) {
        canvas.save();
        canvas.translate(8.0 + (i.isEven ? 1.0 : 7.0), 18.0 + i * 11);
        canvas.rotate(i.isEven ? -.55 : .65);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 7, height: 18),
          leaf,
        );
        canvas.restore();
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _HomeIvoryPainter oldDelegate) => false;
}
