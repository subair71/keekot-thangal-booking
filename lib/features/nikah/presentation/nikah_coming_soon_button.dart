import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/localization/app_language.dart';
import 'nikah_coming_soon.dart';
import '../../../app/theme/sanctuary_tokens.dart';

class NikahComingSoonButton extends StatefulWidget {
  const NikahComingSoonButton({super.key});

  @override
  State<NikahComingSoonButton> createState() => _NikahComingSoonButtonState();
}

class _NikahComingSoonButtonState extends State<NikahComingSoonButton>
    with SingleTickerProviderStateMixin {
  static const _radius = BorderRadius.all(Radius.circular(9));
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );
  Timer? _repeat;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    if (!animate) {
      _repeat?.cancel();
      _repeat = null;
      _sweep.reset();
    } else if (_repeat == null) {
      _sweep.forward(from: 0);
      _repeat = Timer.periodic(const Duration(seconds: 3), (_) {
        _sweep.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    _repeat?.cancel();
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: RepaintBoundary(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: _radius,
          gradient: LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [
              SanctuaryDecor.nikahGold1,
              SanctuaryDecor.nikahGold2,
              SanctuaryDecor.nikahGold3,
              SanctuaryDecor.nikahGold4,
              SanctuaryDecor.nikahGold5,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: SanctuaryDecor.nikahGoldShadow,
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: _radius,
            onTap: () => showNikahComingSoon(context),
            child: CustomPaint(
              painter: _GoldSweep(_sweep),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: AppText(
                  'Coming soon',
                  style: TextStyle(
                    color: SanctuaryDecor.nikahGoldInk,
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _GoldSweep extends CustomPainter {
  _GoldSweep(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(9),
    );
    final t = progress.value;
    if (t > 0 && t < 1) {
      final eased = t * t * (3 - 2 * t);
      final center = Offset(
        size.width * (-.33 + 1.66 * eased),
        size.height / 2,
      );
      final spread = Offset(size.width * .20, size.height * .35);
      canvas.drawRRect(
        bounds,
        Paint()
          ..shader = ui.Gradient.linear(
            center - spread,
            center + spread,
            const [
              SanctuaryDecor.nikahShineClear,
              SanctuaryDecor.nikahShineStrong,
              SanctuaryDecor.nikahShineFaint,
              SanctuaryDecor.nikahShineSoft,
              SanctuaryDecor.nikahShineClear,
            ],
            const [0, .45, .70, .78, 1],
          ),
      );
    }
    canvas.drawRRect(
      bounds.deflate(.35),
      Paint()
        ..color = SanctuaryDecor.nikahGoldStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7,
    );
  }

  @override
  bool shouldRepaint(_GoldSweep oldDelegate) =>
      progress != oldDelegate.progress;
}
