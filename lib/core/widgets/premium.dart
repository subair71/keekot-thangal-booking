import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'image_sizing.dart';

/// Marks a subtree drawn on a deep premium surface (emerald, plum, teal or
/// slate) so shared controls such as [MobileHeaderButton] switch to their
/// light-on-dark style.
class PremiumOnDark extends InheritedWidget {
  const PremiumOnDark({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PremiumOnDark>() != null;

  @override
  bool updateShouldNotify(PremiumOnDark oldWidget) => false;
}

/// Header colour for each mobile workspace in the premium redesign.
Color premiumHeaderColor(Color workspaceInk) {
  if (workspaceInk == SanctuaryPalette.nikah) {
    return SanctuaryDecor.premiumNikah;
  }
  if (workspaceInk == SanctuaryPalette.khadim ||
      workspaceInk == SanctuaryPalette.admin) {
    return workspaceInk;
  }
  return SanctuaryDecor.premiumDeep;
}

/// A white card with the premium hairline border and an optional soft lift.
class PremiumCard extends StatelessWidget {
  const PremiumCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.lifted = false,
    this.radius = SanctuaryRadius.lg,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool lifted;
  final double radius;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: lifted ? null : Border.all(color: SanctuaryPalette.hairline),
      boxShadow: lifted
          ? const [
              BoxShadow(
                color: SanctuaryDecor.premiumCardShadow,
                blurRadius: 40,
                spreadRadius: -14,
                offset: Offset(0, 18),
              ),
            ]
          : null,
    ),
    child: Padding(padding: padding, child: child),
  );
}

/// Deep header with a curved base used at the top of premium screens.
class PremiumHeader extends StatelessWidget {
  const PremiumHeader({
    super.key,
    required this.child,
    this.color = SanctuaryDecor.premiumDeep,
    this.image,
    this.imageOpacity = .55,
    this.padding = const EdgeInsets.fromLTRB(22, 18, 22, 28),
  });
  final Widget child;
  final Color color;
  final String? image;
  final double imageOpacity;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => PremiumOnDark(
    child: Material(
      color: color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(SanctuaryRadius.xl),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (image != null) ...[
            Positioned.fill(
              // Image opacity avoids the offscreen layer an Opacity widget needs.
              child: Image.asset(
                image!,
                opacity: AlwaysStoppedAnimation(imageOpacity),
                cacheWidth: screenImageCacheWidth(context),
                fit: BoxFit.cover,
                alignment: const Alignment(.25, -.1),
                excludeFromSemantics: true,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      color.withValues(alpha: .88),
                      color.withValues(alpha: .4),
                      color.withValues(alpha: .94),
                    ],
                    stops: const [0, .4, .86],
                  ),
                ),
              ),
            ),
          ],
          Padding(padding: padding, child: child),
        ],
      ),
    ),
  );
}

/// The torn edge of a visitor pass. Used only where a real booking is shown:
/// the pass, its confirmation, the bookings list and the next visit on home.
class TicketEdge extends StatelessWidget {
  const TicketEdge({
    super.key,
    this.axis = Axis.horizontal,
    this.color = SanctuaryPalette.outline,
    this.space = 16,
    this.extent = double.infinity,
  });
  final Axis axis;
  final Color color;
  final double space;

  /// Length of the edge; a vertical edge needs one inside a row.
  final double extent;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: axis == Axis.vertical ? space : extent,
      height: axis == Axis.horizontal ? space : extent,
      child: CustomPaint(painter: _TicketEdgePainter(axis, color)),
    ),
  );
}

class _TicketEdgePainter extends CustomPainter {
  const _TicketEdgePainter(this.axis, this.color);
  final Axis axis;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 6.0, step = 12.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    final across = axis == Axis.horizontal;
    final length = across ? size.width : size.height;
    final middle = (across ? size.height : size.width) / 2;
    final count = (length / step).floor();
    final inset = (length - count * step + step - dash) / 2;
    for (var i = 0; i < count; i++) {
      final from = inset + i * step;
      canvas.drawLine(
        across ? Offset(from, middle) : Offset(middle, from),
        across ? Offset(from + dash, middle) : Offset(middle, from + dash),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_TicketEdgePainter old) =>
      old.axis != axis || old.color != color;
}
