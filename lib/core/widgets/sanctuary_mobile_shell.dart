import 'dart:ui' show ImageFilter;

import 'components.dart';
import '../../features/booking/presentation/visit_notice_dialog.dart';
import '../../features/home/presentation/home_booking_sheet.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bootstrap/providers.dart';
import '../../app/theme/app_theme.dart';
import '../localization/app_language.dart';
import '../utils/visit_clock.dart';
import 'home_language_button.dart';
import 'sanctuary_navigation_drawer.dart';

class SanctuaryMobileHeader extends ConsumerWidget {
  const SanctuaryMobileHeader({super.key, this.keyboardOpen = false});
  final bool keyboardOpen;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ml = AppLanguage.of(context) == 'ml';
    final user = ref.watch(authProvider).asData?.value;
    if (keyboardOpen) {
      return SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              const SanctuaryMenuButton(),
              const SanctuaryLoginButton(),
              const Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      AppBrand.name,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontFamily: 'Playfair Display',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    final identity = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          ml ? AppBrand.name : 'KEEKKOTT SAYYID\nATTAKOYA THANGAL',
          style: const TextStyle(
            fontFamily: 'Playfair Display',
            fontSize: 12,
            height: 1.35,
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (!ml && MediaQuery.textScalerOf(context).scale(1) <= 1.3)
          const _MaqamSubtitle(),
      ],
    );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          padding: EdgeInsets.zero,
          tooltip: tr(context, 'My Pass'),
          onPressed: () => context.go('/my-bookings'),
          icon: const Icon(Icons.confirmation_number_outlined, size: 19),
        ),
        if (user == null) const SanctuaryLoginButton(),
      ],
    );
    return ClipRect(
      child: RepaintBoundary(
        child: ColoredBox(
          color: AppColors.canvas,
          child: SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      const SanctuaryMenuButton(),
                      Expanded(child: identity),
                      controls,
                    ],
                  ),
                ),
                const SanctuaryGateStatus(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Matches the compact web header subtitle; wraps with accessible text sizes.
class _MaqamSubtitle extends StatelessWidget {
  const _MaqamSubtitle();

  @override
  Widget build(BuildContext context) => const AppText(
    'Chavakkad Maqam',
    style: TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      fontSize: 11,
      height: 1.2,
      color: AppColors.muted,
    ),
  );
}

class SanctuaryGateStatus extends ConsumerWidget {
  const SanctuaryGateStatus({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(configurationProvider);
    final day = VisitClock.today();
    final availability = ref.watch(availabilityProvider(day));
    final c = config.asData?.value;
    final a = availability.asData?.value;
    String label = 'Checking visiting hours…';
    if (config.hasError || availability.hasError) {
      label = 'Visiting hours unavailable';
    } else if (c != null && a != null) {
      // Use server time to avoid an incorrect gate status from the device clock.
      final custom = c.dateHours[day] as Map?;
      final open = VisitClock.epoch(
        day,
        custom?['openingTime'] as String? ?? c.openingTime,
      );
      final close = VisitClock.epoch(
        day,
        custom?['closingTime'] as String? ?? c.closingTime,
      );
      final inHours = !a.closed && a.serverNow >= open && a.serverNow < close;
      label =
          '${tr(context, a.closed
              ? 'No visits today'
              : inHours
              ? 'Within visiting hours'
              : 'Outside visiting hours')} · ${c.hoursForDate(day)}';
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      decoration: const BoxDecoration(
        color: AppColors.ivory,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        runSpacing: 2,
        children: [
          AppText(
            label,
            style: const TextStyle(
              fontSize: 10,
              height: 1.4,
              color: AppColors.muted,
            ),
          ),
          const AppText(
            'Free entry',
            style: TextStyle(
              fontSize: 9,
              height: 1.6,
              color: AppColors.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

class SanctuaryHeroHeader extends ConsumerWidget {
  const SanctuaryHeroHeader({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guest = ref.watch(authProvider).asData?.value == null;
    final title = compact ? '${AppBrand.name} MAQAM' : AppBrand.name;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    final identity = Row(
      children: [
        Container(
          width: compact ? 36 : 44,
          height: compact ? 36 : 44,
          padding: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: HomeColors.ivory,
            border: Border.all(color: HomeColors.gold),
          ),
          child: ClipOval(child: Emblem(size: compact ? 34 : 42)),
        ),
        SizedBox(width: compact ? 6 : 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tooltip(
                message: tr(context, title),
                child: AppText(
                  title,
                  maxLines: largeText ? null : 2,
                  overflow: largeText ? null : TextOverflow.ellipsis,
                  semanticsLabel: title,
                  style: TextStyle(
                    fontFamily: 'Playfair Display',
                    fontSize: compact ? 12 : 14,
                    height: 1.2,
                    color: compact ? HomeColors.primary : HomeColors.ivory,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!compact)
                AppText(
                  AppLanguage.of(context) == 'ml'
                      ? 'Chavakkad, Kerala'
                      : 'Chavakkad Maqam',
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.3,
                    color: HomeColors.sand,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    final controls = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 2,
      children: [
        HomeLanguageButton(overlay: !compact),
        _icon(
          context,
          Icons.confirmation_number_outlined,
          guest ? 'Visitor login' : 'My Pass',
          guest ? '/login' : '/my-bookings',
        ),
        _icon(
          context,
          Icons.notifications_none,
          'Notifications',
          '/notifications',
        ),
        SanctuaryMenuButton(overlay: !compact),
      ],
    );
    final header = SafeArea(
      bottom: false,
      child: Padding(
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
            : const EdgeInsets.fromLTRB(16, 12, 12, 8),
        child: LayoutBuilder(
          builder: (context, c) {
            if (c.maxWidth < 305 || largeText) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [identity, const SizedBox(height: 6), controls],
              );
            }
            return Row(
              children: [
                Expanded(child: identity),
                const SizedBox(width: 4),
                controls,
              ],
            );
          },
        ),
      ),
    );
    if (!compact) return header;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: HomeColors.ivory,
        border: Border(bottom: BorderSide(color: HomeColors.outline)),
      ),
      child: header,
    );
  }

  Widget _icon(
    BuildContext context,
    IconData icon,
    String label,
    String route,
  ) => IconButton(
    key: !compact && route == '/login'
        ? const ValueKey('navigation-login')
        : null,
    tooltip: tr(context, label),
    onPressed: () => context.go(route),
    style: IconButton.styleFrom(
      minimumSize: const Size(44, 44),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      foregroundColor: compact ? HomeColors.primary : HomeColors.ivory,
      backgroundColor: compact
          ? Colors.transparent
          : HomeColors.emerald.withValues(alpha: .65),
      side: compact ? BorderSide.none : const BorderSide(color: Colors.white38),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    icon: Icon(icon, size: 19),
  );
}

class SanctuaryMobileNavigation extends ConsumerWidget {
  const SanctuaryMobileNavigation({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
    final showScanner =
        user != null && (user.admin || (user.khadim && user.can('gate')));
    final destinations = [
      ('/', 'Home', Icons.home_outlined, Icons.home_rounded),
      (
        '/book',
        'Book Slot',
        Icons.calendar_month_outlined,
        Icons.calendar_month_rounded,
      ),
      if (showScanner)
        (
          '/admin/gate',
          'Scan visitor pass',
          Icons.qr_code_scanner,
          Icons.qr_code_scanner,
        ),
      (
        '/?section=remembrance',
        'Remembrance',
        Icons.auto_stories_outlined,
        Icons.auto_stories_rounded,
      ),
      (
        '/?section=guide',
        'Etiquette',
        Icons.volunteer_activism_outlined,
        Icons.volunteer_activism_rounded,
      ),
    ];
    final uri = GoRouterState.of(context).uri;
    final selectedRoute = uri.path.startsWith('/book')
        ? '/book'
        : uri.path == '/'
        ? (['remembrance', 'guide'].contains(uri.queryParameters['section'])
              ? '/?section=${uri.queryParameters['section']}'
              : '/')
        : uri.path;
    final index = destinations.indexWhere((item) => item.$1 == selectedRoute);
    final sideInset = MediaQuery.sizeOf(context).width < 360 ? 12.0 : 16.0;
    // The shell reserves the bar's height, keeping page content reachable.
    // Natural-height cells allow Malayalam and accessibility text to wrap.
    return SafeArea(
      top: false,
      minimum: EdgeInsets.fromLTRB(sideInset, 0, sideInset, 16),
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(36),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.forest.withValues(alpha: .12),
                    blurRadius: 28,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(36),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Material(
                    color: Colors.white.withValues(alpha: .95),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(36),
                      side: const BorderSide(color: HomeColors.outline),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: sideInset == 12 ? 0 : 4,
                        vertical: 4,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < destinations.length; i++)
                            Expanded(
                              child: Semantics(
                                selected: i == index,
                                child: Ink(
                                  decoration: BoxDecoration(
                                    color: i == index
                                        ? null
                                        : Colors.transparent,
                                    gradient: i == index
                                        ? const LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              Color(0xFFE2F3E7),
                                              Color(0xFFBEE3CC),
                                            ],
                                          )
                                        : null,
                                    borderRadius: BorderRadius.circular(28),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(28),
                                    key: ValueKey(
                                      'bottom-navigation-${destinations[i].$1}',
                                    ),
                                    onTap: () {
                                      final route = destinations[i].$1;
                                      if (uri.path == '/' && route == '/book') {
                                        showHomeBookingSheet(context);
                                      } else if (route == '/book') {
                                        startVisitorBooking(context);
                                      } else {
                                        context.go(route);
                                      }
                                    },
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 56,
                                        minWidth: 44,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
                                          horizontal: 0,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              i == index
                                                  ? destinations[i].$4
                                                  : destinations[i].$3,
                                              size: 22,
                                              color: i == index
                                                  ? HomeColors.primary
                                                  : AppColors.muted,
                                            ),
                                            const SizedBox(height: 4),
                                            AppText(
                                              destinations[i].$2,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 11,
                                                height: 1.4,
                                                fontWeight: i == index
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: i == index
                                                    ? HomeColors.primary
                                                    : AppColors.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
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
}
