import 'dart:async';

import 'package:flutter/material.dart';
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

/// Both the Home banner and booking notice use the same expiry and resume clock.
final activeHomeNoticeProvider = Provider.autoDispose<HomeNotice?>((ref) {
  final notice = ref.watch(
    configurationProvider.select((c) => c.asData?.value.homeNotice),
  );
  final now = ref.watch(homeNoticeClockProvider)();
  if (notice == null || !notice.visibleAt(now)) return null;
  final expiry = Timer(
    Duration(milliseconds: notice.expiresAt - now.millisecondsSinceEpoch),
    ref.invalidateSelf,
  );
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(expiry.cancel);
  ref.onDispose(lifecycle.dispose);
  return notice;
});

class HomeNoticeBanner extends ConsumerWidget {
  const HomeNoticeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref.watch(activeHomeNoticeProvider);
    if (notice == null && !SanctuaryLayout.mobile(context)) {
      return const SizedBox.shrink();
    }
    return Padding(
      key: notice == null ? null : const ValueKey('home-notice-banner'),
      padding: const EdgeInsets.only(bottom: 12),
      child: HomeNoticeCard(key: ValueKey(notice?.identity), notice: notice),
    );
  }
}

class HomeNoticeCard extends ConsumerWidget {
  const HomeNoticeCard({super.key, required this.notice, this.animate = true});
  final HomeNotice? notice;
  final bool animate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = notice;
    final mobile = SanctuaryLayout.mobile(context);
    final message = [
      tr(context, mobile ? 'Visit notice' : 'Important visit notice'),
      if (current != null) tr(context, VisitClock.dayLabel(current.visitDate)),
      current?.reason ??
          tr(
            context,
            'Check the date and time on your pass before you travel.',
          ),
    ].join(' · ');
    final line = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: mobile ? 10 : 6,
      ),
      child: Row(
        crossAxisAlignment: mobile
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Icon(
            mobile ? Icons.info_outline : Icons.campaign_outlined,
            size: 18,
            color: HomeColors.primary,
          ),
          const SizedBox(width: 9),
          Expanded(
            // On phones the whole notice wraps in place: a scrolling ticker is
            // hard to read for older visitors and with large text.
            child: mobile
                ? Text(
                    message,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                    ),
                  )
                : NoticeReasonTicker(
                    text: message,
                    animate: animate,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
          if (current != null &&
              ref.watch(authProvider).asData?.value?.admin == true)
            IconButton(
              key: const ValueKey('home-notice-edit-button'),
              tooltip: tr(context, 'Edit notice'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => context.go('/admin/notices'),
              icon: const Icon(Icons.edit_outlined, size: 18),
            ),
        ],
      ),
    );
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final banner = Semantics(
      container: true,
      liveRegion: current != null,
      child: mobile
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: SanctuaryPalette.infoTint,
                borderRadius: BorderRadius.circular(10),
                border: const Border(
                  left: BorderSide(color: SanctuaryPalette.infoLine, width: 3),
                ),
              ),
              child: line,
            )
          : _NoticeHighlight(
              animate: animate && !reduceMotion,
              restingColor: SanctuaryDecor.noticeHighlightRest,
              child: line,
            ),
    );
    if (current == null || !animate || reduceMotion) return banner;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
      child: banner,
    );
  }
}

/// Pulse only the yellow surface so the announcement stays readable throughout.
class _NoticeHighlight extends StatefulWidget {
  const _NoticeHighlight({
    required this.animate,
    required this.restingColor,
    required this.child,
  });

  final bool animate;
  final Color restingColor;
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
            widget.restingColor,
            SanctuaryDecor.noticeHighlight,
            Curves.easeInOut.transform(pulse.value),
          ),
          border: Border.all(color: SanctuaryDecor.noticeHighlightLine),
          borderRadius: BorderRadius.circular(12),
        ),
        child: child,
      ),
      child: widget.child,
    ),
  );
}
