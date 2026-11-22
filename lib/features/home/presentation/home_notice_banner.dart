import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../notifications/domain/home_notice.dart';
import 'notice_reason_ticker.dart';

final homeNoticeClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

class HomeNoticeBanner extends ConsumerStatefulWidget {
  const HomeNoticeBanner({super.key});

  @override
  ConsumerState<HomeNoticeBanner> createState() => _HomeNoticeBannerState();
}

class _HomeNoticeBannerState extends ConsumerState<HomeNoticeBanner> {
  Timer? expiry;
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    expiry?.cancel();
    lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notice = ref.watch(configurationProvider).asData?.value.homeNotice;
    final now = ref.read(homeNoticeClockProvider)();
    expiry?.cancel();
    if (notice == null || !notice.visibleAt(now)) {
      return const SizedBox.shrink();
    }
    expiry = Timer(
      Duration(milliseconds: notice.expiresAt - now.millisecondsSinceEpoch),
      () {
        if (mounted) setState(() {});
      },
    );
    return Padding(
      key: const ValueKey('home-notice-banner'),
      padding: const EdgeInsets.only(bottom: 12),
      child: HomeNoticeCard(key: ValueKey(notice.identity), notice: notice),
    );
  }
}

class HomeNoticeCard extends ConsumerWidget {
  const HomeNoticeCard({super.key, required this.notice, this.animate = true});
  final HomeNotice notice;
  final bool animate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate && !reduceMotion ? 0 : 1, end: 1),
      duration: animate && !reduceMotion
          ? const Duration(milliseconds: 380)
          : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, -12 * (1 - value)),
          child: child,
        ),
      ),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: _NoticeHighlight(
          animate: animate && !reduceMotion,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.campaign_outlined,
                      color: Color(0xFF8C571B),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const AppText(
                            'Important visit notice',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 13,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          AppText(
                            VisitClock.dayLabel(notice.visitDate),
                            style: const TextStyle(
                              color: Color(0xFF8C571B),
                              fontSize: 11,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (ref.watch(authProvider).asData?.value?.admin ==
                        true) ...[
                      const SizedBox(width: 8),
                      TextButton.icon(
                        key: const ValueKey('home-notice-edit-button'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF8C571B),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => context.go('/admin/notices'),
                        icon: const Icon(Icons.edit_outlined, size: 14),
                        label: const AppText(
                          'Edit notice',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                LayoutBuilder(
                  builder: (context, constraints) => NoticeReasonTicker(
                    text: notice.reason,
                    animate: animate,
                    style: TextStyle(
                      color: AppColors.ink,
                      height: 1.5,
                      fontSize: constraints.maxWidth >= 600 ? 48 : 32,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pulse only the yellow surface so the announcement stays readable throughout.
class _NoticeHighlight extends StatefulWidget {
  const _NoticeHighlight({required this.animate, required this.child});

  final bool animate;
  final Widget child;

  @override
  State<_NoticeHighlight> createState() => _NoticeHighlightState();
}

class _NoticeHighlightState extends State<_NoticeHighlight>
    with SingleTickerProviderStateMixin {
  late final pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  void syncAnimation() {
    if (widget.animate && TickerMode.valuesOf(context).enabled) {
      if (!pulse.isAnimating) pulse.repeat(reverse: true);
    } else {
      pulse.stop();
      pulse.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _NoticeHighlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) syncAnimation();
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: pulse,
      builder: (context, child) => DecoratedBox(
        key: const ValueKey('home-notice-highlight'),
        decoration: BoxDecoration(
          color: Color.lerp(
            const Color(0xFFFFF3A3),
            const Color(0xFFFFD84D),
            Curves.easeInOut.transform(pulse.value),
          ),
          border: Border.all(color: const Color(0xFFD5A600)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: child,
      ),
      child: widget.child,
    ),
  );
}
