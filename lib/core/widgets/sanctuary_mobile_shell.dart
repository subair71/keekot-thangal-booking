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
  const SanctuaryHeroHeader({super.key, this.pageTitle});
  final String? pageTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guest = ref.watch(authProvider).asData?.value == null;
    final stackLanguage =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(14) > 20;
    return ColoredBox(
      color: MaqamColors.ivory,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
          child: Row(
            children: [
              const SanctuaryMenuButton(branded: true),
              const SizedBox(width: 10),
              Expanded(
                child: pageTitle != null
                    ? AppText(
                        pageTitle!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: MaqamColors.deep,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppText(
                            'Assalamu alaikum',
                            style: TextStyle(
                              fontSize: 17,
                              color: MaqamColors.deep,
                              height: 1.25,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (MediaQuery.textScalerOf(context).scale(14) <= 20)
                            const AppText(
                              AppBrand.name,
                              style: TextStyle(
                                fontSize: 10,
                                height: 1.35,
                                color: MaqamColors.forest,
                              ),
                            ),
                          if (MediaQuery.textScalerOf(context).scale(14) <= 20)
                            AppText(
                              AppLanguage.of(context) == 'ml'
                                  ? 'Chavakkad, Kerala'
                                  : 'Chavakkad Maqam',
                              style: const TextStyle(fontSize: 11, height: 1.3),
                            ),
                          if (stackLanguage) const HomeLanguageButton(),
                        ],
                      ),
              ),
              if (pageTitle == null && !stackLanguage)
                const HomeLanguageButton(),
              if (pageTitle == null)
                IconButton(
                  tooltip: tr(context, 'Notifications'),
                  onPressed: () => context.go('/notifications'),
                  icon: const Icon(Icons.notifications_none_rounded, size: 22),
                ),
              IconButton(
                key: guest ? const ValueKey('navigation-login') : null,
                tooltip: tr(context, guest ? 'Visitor login' : 'My Pass'),
                onPressed: () => context.go(guest ? '/login' : '/my-bookings'),
                style: IconButton.styleFrom(
                  backgroundColor: MaqamColors.sage,
                  minimumSize: const Size(44, 44),
                ),
                icon: const Icon(Icons.person_outline_rounded, size: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
        'Book',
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
        '/?section=videos',
        'Media',
        Icons.video_library_outlined,
        Icons.video_library,
      ),
      ('/my-bookings', 'My Pass', Icons.badge_outlined, Icons.badge),
    ];
    final uri = GoRouterState.of(context).uri;
    final selectedRoute = switch (uri.path) {
      '/' when uri.queryParameters['section'] == 'videos' => '/?section=videos',
      '/'
          when uri.queryParameters['section'] == null ||
              uri.queryParameters['section'] == 'heritage' =>
        '/',
      '/book' || '/book/confirmation' => '/book',
      final path
          when path.startsWith('/pass/') ||
              path.startsWith('/book/success/') ||
              path.startsWith('/booking/') =>
        '/my-bookings',
      '/login' => uri.queryParameters['next'],
      '/' => null,
      _ => uri.path,
    };
    return Material(
      color: MaqamColors.forest,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in destinations)
              Expanded(
                child: Semantics(
                  selected: item.$1 == selectedRoute,
                  child: InkWell(
                    key: ValueKey('bottom-navigation-${item.$1}'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      if (item.$1 == '/book') {
                        if (uri.path == '/' &&
                            uri.queryParameters['section'] != 'videos') {
                          showHomeBookingSheet(context);
                        } else {
                          startVisitorBooking(context);
                        }
                      } else {
                        context.go(item.$1);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 2,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            item.$1 == selectedRoute ? item.$4 : item.$3,
                            size: 22,
                            color: item.$1 == selectedRoute
                                ? MaqamColors.ivory
                                : MaqamColors.sage,
                          ),
                          const SizedBox(height: 4),
                          AppText(
                            item.$2,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.35,
                              fontWeight: item.$1 == selectedRoute
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: item.$1 == selectedRoute
                                  ? MaqamColors.ivory
                                  : MaqamColors.sage,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
