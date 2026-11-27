import 'dart:async';

import 'package:flutter/material.dart';

/// A single-line announcement. Reduced motion and static previews allow
/// visitors to scroll the text themselves.
class NoticeReasonTicker extends StatefulWidget {
  const NoticeReasonTicker({
    super.key,
    required this.text,
    required this.style,
    this.animate = true,
  });

  final String text;
  final TextStyle style;
  final bool animate;

  @override
  State<NoticeReasonTicker> createState() => _NoticeReasonTickerState();
}

class _NoticeReasonTickerState extends State<NoticeReasonTicker>
    with SingleTickerProviderStateMixin {
  late final motion = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) pauseBeforePass();
    });
  Timer? pause;
  double distance = 0;
  String message = '';
  bool hovered = false;

  void pauseBeforePass() {
    pause?.cancel();
    if (hovered || distance == 0) return;
    pause = Timer(const Duration(seconds: 2), () => motion.forward(from: 0));
  }

  void configure(double travel, String line) {
    if (distance == travel && message == line) return;
    if (travel == 0) hovered = false;
    distance = travel;
    message = line;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || distance != travel || message != line) return;
      pause?.cancel();
      motion.stop();
      motion.value = 0;
      if (travel == 0) return;
      motion.duration = Duration(milliseconds: (travel / 45 * 1000).ceil());
      pauseBeforePass();
    });
  }

  void hover(bool value) {
    hovered = value;
    if (value) {
      pause?.cancel();
      motion.stop();
    } else if (distance > 0 && motion.duration != null) {
      if (motion.value == 1) {
        pauseBeforePass();
      } else {
        motion.forward();
      }
    }
  }

  @override
  void dispose() {
    pause?.cancel();
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    final line = widget.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final text = Text(line, style: style, maxLines: 1, softWrap: false);
    if (!widget.animate ||
        !TickerMode.valuesOf(context).enabled ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      configure(0, line);
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: text,
      );
    }

    return Semantics(
      label: line,
      child: ExcludeSemantics(
        child: MouseRegion(
          onEnter: (_) => hover(true),
          onExit: (_) => hover(false),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final painter = TextPainter(
                text: TextSpan(text: line, style: style),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
                locale: Localizations.maybeLocaleOf(context),
                maxLines: 1,
              )..layout();
              final height = painter.height.ceilToDouble() + 2;
              final width = painter.width;
              painter.dispose();
              final travel = constraints.maxWidth + width;
              configure(travel, line);
              return RepaintBoundary(
                child: ClipRect(
                  child: SizedBox(
                    height: height,
                    child: AnimatedBuilder(
                      animation: motion,
                      builder: (context, child) {
                        final offset = -travel * motion.value;
                        return Transform.translate(
                          key: const ValueKey('notice-reason-motion'),
                          offset: Offset(
                            offset <= -width ? offset + travel : offset,
                            0,
                          ),
                          child: child,
                        );
                      },
                      child: OverflowBox(
                        alignment: Alignment.centerLeft,
                        minWidth: 0,
                        maxWidth: double.infinity,
                        child: text,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
