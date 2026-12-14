import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../../../app/theme/sanctuary_tokens.dart';

/// A feathered cutout of the trees in the mobile hero's original photograph.
/// Both layers use the same centered cover crop at every aspect ratio.
class HomeHeroFoliage extends StatefulWidget {
  const HomeHeroFoliage({super.key});

  @override
  State<HomeHeroFoliage> createState() => _HomeHeroFoliageState();
}

class _HomeHeroFoliageState extends State<HomeHeroFoliage>
    with WidgetsBindingObserver {
  // The drift is under two logical pixels. 25 fps is sufficient for it.
  static const _frame = Duration(milliseconds: 40);
  static const _framesPerLoop = 175;
  final _phase = ValueNotifier<double>(0);
  Timer? _timer;
  int _frameIndex = 0;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    _updateClock(WidgetsBinding.instance.lifecycleState);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _updateClock(state);

  void _updateClock(AppLifecycleState? state) {
    if (!_visible || (state != null && state != AppLifecycleState.resumed)) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    if (_timer != null) return;
    final start = _frameIndex;
    _timer = Timer.periodic(_frame, (timer) {
      _frameIndex = (start + timer.tick) % _framesPerLoop;
      _phase.value = 2 * math.pi * _frameIndex / _framesPerLoop;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: ValueListenableBuilder<double>(
        valueListenable: _phase,
        child: Image.asset(
          'assets/brand/maqam-hero-foliage.webp',
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
        builder: (_, phase, trees) {
          final sway = Offset(
            1.55 * math.sin(phase),
            .75 * math.sin(2 * phase),
          );
          return Transform.translate(
            offset: sway,
            child: ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) {
                final center = Offset(
                  bounds.width * (.38 + .19 * math.sin(phase - .78)),
                  bounds.height * .34,
                );
                final spread = Offset(bounds.width * .25, bounds.width * .18);
                return ui.Gradient.linear(
                  center - spread,
                  center + spread,
                  const [
                    SanctuaryDecor.foliageGlowClear,
                    SanctuaryDecor.foliageGlowStrong,
                    SanctuaryDecor.foliageGlowFaint,
                    SanctuaryDecor.foliageGlowSoft,
                    SanctuaryDecor.foliageGlowClear,
                  ],
                  const [0, .39, .65, .80, 1],
                );
              },
              child: trees!,
            ),
          );
        },
      ),
    ),
  );
}
