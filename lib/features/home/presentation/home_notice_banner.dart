import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../notifications/domain/home_notice.dart';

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
    if (notice == null) return const SizedBox.shrink();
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
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.white,
            border: Border.all(color: AppColors.outline),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: AppColors.secondary,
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
                            'Visit notice',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 13,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          AppText(
                            VisitClock.dayLabel(notice.visitDate),
                            style: const TextStyle(
                              color: AppColors.secondary,
                              fontSize: 11,
                              height: 1.2,
                              fontWeight: FontWeight.w500,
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
                          foregroundColor: AppColors.secondary,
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
                Text(
                  notice.reason,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
