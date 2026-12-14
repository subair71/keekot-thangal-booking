import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../feedback/app_haptics.dart';
import '../localization/app_language.dart';
import '../offline/connectivity.dart';

/// A soft pulsing placeholder block. The pulse stops when the platform asks
/// for reduced motion.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 12,
    this.radius = SanctuaryRadius.sm,
  });
  final double? width;
  final double height, radius;
  @override
  Widget build(BuildContext context) => _SkeletonPulse(
    child: Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: SanctuaryPalette.divider,
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}

class _SkeletonPulse extends StatefulWidget {
  const _SkeletonPulse({required this.child});
  final Widget child;
  @override
  State<_SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<_SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: .55,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _controller, child: widget.child);
}

/// Placeholder with the same outline as a booking or pass card, so content
/// does not jump when it arrives.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.lines = 2, this.button = true});
  final int lines;
  final bool button;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(SanctuarySpacing.lg),
    decoration: BoxDecoration(
      color: SanctuaryPalette.surface,
      borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
      border: Border.all(color: SanctuaryPalette.outline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBox(width: 96, height: 10),
        const SizedBox(height: SanctuarySpacing.md),
        const SkeletonBox(width: 200, height: 18),
        for (var i = 0; i < lines; i++) ...[
          const SizedBox(height: SanctuarySpacing.sm),
          SkeletonBox(width: i.isEven ? 160 : 120),
        ],
        if (button) ...[
          const SizedBox(height: SanctuarySpacing.lg),
          const SkeletonBox(height: 44, radius: SanctuaryRadius.md),
        ],
      ],
    ),
  );
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 3});
  final int count;
  @override
  Widget build(BuildContext context) => Semantics(
    label: tr(context, 'Loading…'),
    liveRegion: true,
    child: ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(height: SanctuarySpacing.md),
            SkeletonCard(lines: i == count - 1 ? 1 : 2, button: i < 2),
          ],
        ],
      ),
    ),
  );
}

/// Thin banner shown while the browser reports no connection.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key, this.safeTop = false});
  final bool safeTop;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = !ref.isOnline;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: !offline
          ? const SizedBox(width: double.infinity)
          : Material(
              color: SanctuaryPalette.warningInk,
              child: SafeArea(
                top: safeTop,
                bottom: false,
                child: Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SanctuarySpacing.lg,
                      vertical: SanctuarySpacing.sm,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.cloud_off_outlined,
                          size: 18,
                          color: SanctuaryPalette.warningTint,
                        ),
                        const SizedBox(width: SanctuarySpacing.sm),
                        Expanded(
                          child: AppText(
                            "You're offline. Saved passes are still available.",
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: SanctuaryPalette.warningTint,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Marks a pass that is shown from the copy saved on this device.
class SavedPassLabel extends StatelessWidget {
  const SavedPassLabel({super.key});
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SanctuarySpacing.sm,
        vertical: SanctuarySpacing.xs,
      ),
      decoration: BoxDecoration(
        color: SanctuaryPalette.selected,
        borderRadius: BorderRadius.circular(SanctuaryRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.offline_pin_outlined,
            size: 16,
            color: SanctuaryPalette.primaryAlt,
          ),
          const SizedBox(width: SanctuarySpacing.xs),
          AppText(
            'Saved pass · works offline',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: SanctuaryPalette.primaryAlt,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Gold check that scales in once when a booking is confirmed, with a strong
/// haptic. Shown without motion when the platform asks for reduced motion.
class SuccessCheck extends StatefulWidget {
  const SuccessCheck({super.key, this.size = 64});
  final double size;
  @override
  State<SuccessCheck> createState() => _SuccessCheckState();
}

class _SuccessCheckState extends State<SuccessCheck> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppHaptics.success();
    });
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: tr(context, 'Booking confirmed'),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: still ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutBack,
        builder: (context, t, child) =>
            Transform.scale(scale: t, child: child),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: const BoxDecoration(
            color: SanctuaryPalette.accent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check_rounded,
            color: SanctuaryPalette.surface,
            size: widget.size * .56,
          ),
        ),
      ),
    );
  }
}

/// Lets a booking card fly into the visitor pass between screens.
class PassHero extends StatelessWidget {
  const PassHero({super.key, required this.bookingId, required this.child});
  final String bookingId;
  final Widget child;
  @override
  Widget build(BuildContext context) => Hero(
    tag: 'pass-$bookingId',
    child: Material(type: MaterialType.transparency, child: child),
  );
}
