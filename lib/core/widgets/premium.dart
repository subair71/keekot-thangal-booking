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
    this.radius = 24,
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
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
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
