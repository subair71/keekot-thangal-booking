import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';

/// Joins the photographic hero to the ivory home content without a hard seam.
/// Paints behind the first card so the compact gap still has a soft colour fade.
class HomeIvoryTransition extends StatelessWidget {
  const HomeIvoryTransition({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(
      key: ValueKey('home-ivory-blend'),
      width: double.infinity,
      height: 44,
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
            SanctuaryDecor.ivoryTransitionDeep,
            SanctuaryDecor.ivoryTransitionMid,
            SanctuaryDecor.ivoryTransitionLight,
            HomeColors.page,
          ],
          stops: [0, .25, .6, 1],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(covariant _HomeIvoryPainter oldDelegate) => false;
}
