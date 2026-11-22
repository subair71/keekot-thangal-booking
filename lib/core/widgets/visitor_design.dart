import 'package:material_ui/material_ui.dart';

import '../localization/app_language.dart';

abstract final class VisitorInk {
  static const canvas = Color(0xfffaf7f2);
  static const card = Color(0xfff7f3e8);
  static const line = Color(0xffe0d5c1);
  static const green = Color(0xff143d2b);
  static const deep = Color(0xff0c2319);
  static const gold = Color(0xffc5a059);
  static const lightGold = Color(0xfff3d89b);
  static const ochre = Color(0xff86682e);
  static const ink = Color(0xff1a2e25);
  static const muted = Color(0xff5e6d64);
  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff164430), Color(0xff293e26), Color(0xff0b2117)],
  );
  static TextStyle title(double size, [Color color = ink]) => TextStyle(
    fontFamily: 'Cormorant Garamond',
    fontWeight: FontWeight.w700,
    fontSize: size,
    height: 1.16,
    letterSpacing: -.15,
    color: color,
  );
  static const eyebrow = TextStyle(
    fontSize: 9.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.1,
    color: ochre,
  );
  static TextStyle body(
    double size, [
    Color color = ink,
    FontWeight weight = FontWeight.w400,
  ]) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.5,
    letterSpacing: 0,
  );
  static BoxDecoration panel({
    Color color = card,
    Color border = line,
    double radius = 16,
    Gradient? gradient,
  }) => BoxDecoration(
    color: gradient == null ? color : null,
    gradient: gradient,
    border: Border.all(color: border),
    borderRadius: BorderRadius.circular(radius),
  );
  static Duration motion(BuildContext context, [int ms = 220]) =>
      MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: ms);
}

class VisitorEntrance extends StatelessWidget {
  const VisitorEntrance({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: VisitorInk.motion(context),
      curve: const Cubic(.22, 1, .36, 1),
      child: child,
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

class VisitorButton extends StatelessWidget {
  const VisitorButton(
    this.label,
    this.onPressed, {
    super.key,
    this.gold = false,
    this.outlined = false,
  });
  final String label;
  final VoidCallback onPressed;
  final bool gold, outlined;
  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      minimumSize: const Size(44, 36),
      backgroundColor: outlined
          ? Colors.white
          : gold
          ? VisitorInk.gold
          : VisitorInk.green,
      foregroundColor: gold
          ? VisitorInk.deep
          : outlined
          ? VisitorInk.green
          : VisitorInk.lightGold,
      shape: StadiumBorder(
        side: outlined
            ? const BorderSide(color: VisitorInk.gold)
            : BorderSide.none,
      ),
    ),
    onPressed: onPressed,
    child: AppText(
      gold && label == 'Book a visit' ? '${tr(context, label)} →' : label,
      semanticsLabel: label,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
    ),
  );
}

class VisitorPill extends StatelessWidget {
  const VisitorPill(
    this.label, {
    super.key,
    this.background = VisitorInk.green,
    this.foreground = VisitorInk.lightGold,
    this.border,
  });
  final String label;
  final Color background, foreground;
  final Color? border;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: VisitorInk.panel(
      color: background,
      border: border ?? background,
      radius: 20,
    ),
    child: AppText(
      label,
      style: VisitorInk.body(9.5, foreground, FontWeight.w700),
    ),
  );
}

class NikahRings extends StatelessWidget {
  const NikahRings({super.key, this.size = 20, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _RingPainter(
      color ?? IconTheme.of(context).color ?? VisitorInk.green,
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9;
    canvas.drawCircle(const Offset(9.2, 13.2), 5.2, pen);
    canvas.drawCircle(const Offset(14.8, 13.2), 5.2, pen);
    canvas.drawPath(
      Path()
        ..moveTo(12, 4.5)
        ..lineTo(13.3, 6.2)
        ..lineTo(12, 7.6)
        ..lineTo(10.7, 6.2)
        ..close(),
      pen..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => oldDelegate.color != color;
}
