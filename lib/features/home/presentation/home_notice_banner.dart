import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/widgets/mobile_reference.dart';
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
    if (notice == null) {
      if (!SanctuaryLayout.mobile(context)) return const SizedBox.shrink();
      return const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: MobileCallout(
          'Visit notice',
          'Check the date and time on your pass before you travel.',
        ),
      );
    }
    return Padding(
      key: const ValueKey('home-notice-banner'),
      padding: const EdgeInsets.only(bottom: 12),
      child: HomeNoticeCard(key: ValueKey(notice.identity), notice: notice),
    );
  }
}

class HomeNoticeCard extends StatelessWidget {
  const HomeNoticeCard({super.key, required this.notice, this.animate = true});
  final HomeNotice notice;
  final bool animate;

  @override
  Widget build(BuildContext context) {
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 600;
            if (compact && SanctuaryLayout.mobile(context)) {
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xffeef3e9),
                  borderRadius: BorderRadius.circular(10),
                  border: const Border(
                    left: BorderSide(color: Color(0xff92a985), width: 3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 18,
                      color: HomeColors.primary,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            children: [
                              const AppText(
                                'Visit notice',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              AppText(
                                '· ${tr(context, VisitClock.dayLabel(notice.visitDate)).replaceFirst(RegExp(r'\s*\d{4}$'), '')}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            notice.reason,
                            style: const TextStyle(fontSize: 11, height: 1.45),
                          ),
                        ],
                      ),
                    ),
                    Consumer(
                      builder: (context, ref, _) =>
                          ref.watch(authProvider).asData?.value?.admin == true
                          ? IconButton(
                              key: const ValueKey('home-notice-edit-button'),
                              tooltip: tr(context, 'Edit notice'),
                              style: IconButton.styleFrom(
                                fixedSize: const Size(48, 48),
                              ),
                              onPressed: () => context.go('/admin/notices'),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              );
            }
            return _NoticeHighlight(
              animate: animate && !reduceMotion,
              restingColor: compact
                  ? const Color(0xFFFFDB57)
                  : const Color(0xFFFFF3A3),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: compact ? 8 : 10,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _NoticeHeader(
                      visitDate: notice.visitDate,
                      compact: compact,
                    ),
                    SizedBox(height: compact ? 4 : 6),
                    NoticeReasonTicker(
                      text: notice.reason,
                      animate: animate,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: compact ? 16 : 48,
                        height: compact ? 22 / 16 : 1.5,
                        fontWeight: compact ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NoticeHeader extends ConsumerWidget {
  const _NoticeHeader({required this.visitDate, required this.compact});

  final String visitDate;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final labels = [
      AppText(
        'Important visit notice',
        style: TextStyle(
          color: AppColors.ink,
          fontSize: compact ? 14 : 13,
          height: 1.2,
          fontWeight: compact ? FontWeight.w600 : FontWeight.w800,
        ),
      ),
      AppText(
        VisitClock.dayLabel(visitDate),
        style: TextStyle(
          color: const Color(0xFF8C571B),
          fontSize: compact ? 12 : 11,
          height: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    ];

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 2,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.campaign_outlined,
              color: Color(0xFF8C571B),
              size: 18,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: compact
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: labels,
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: labels,
                    ),
            ),
          ],
        ),
        if (ref.watch(authProvider).asData?.value?.admin == true)
          TextButton.icon(
            key: const ValueKey('home-notice-edit-button'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF8C571B),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => context.go('/admin/notices'),
            icon: const Icon(Icons.edit_outlined, size: 14),
            label: AppText(
              'Edit notice',
              style: TextStyle(
                fontSize: compact ? 12 : 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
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
