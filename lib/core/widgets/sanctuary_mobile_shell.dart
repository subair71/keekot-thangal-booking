import '../../features/booking/presentation/visit_notice_dialog.dart';
import 'components.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bootstrap/providers.dart';
import '../../app/theme/app_theme.dart';
import '../localization/app_language.dart';
import '../utils/visit_clock.dart';
import 'sanctuary_navigation_drawer.dart';

class VisitHomeHeader extends StatelessWidget {
  const VisitHomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final language = AppLanguage.of(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 12, 8),
        child: Row(
          children: [
            const SanctuaryMenuButton(plain: true),
            const SizedBox(width: 6),
            const Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Emblem(size: 40),
                  SizedBox(width: 7),
                  Flexible(
                    child: AppText(
                      'KEEKKOTT SAYYID ATTAKOYA THANGAL MAQAM',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: VisitColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: tr(context, 'Language'),
              initialValue: language,
              onSelected: (value) => AppLanguage.select(context, value),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'en', child: Text('English')),
                PopupMenuItem(value: 'ml', child: Text('മലയാളം')),
              ],
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                margin: const EdgeInsets.only(left: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: VisitColors.border),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Text(language.toUpperCase()),
                    const Icon(Icons.expand_more, size: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
                const _GateStatus(),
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

class _GateStatus extends ConsumerWidget {
  const _GateStatus();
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
      ('/nikah', 'Nikah', Icons.circle_outlined, Icons.circle_rounded),
      (
        '/?section=guide',
        'Etiquette',
        Icons.volunteer_activism_outlined,
        Icons.volunteer_activism_rounded,
      ),
    ];
    final uri = GoRouterState.of(context).uri;
    final selectedRoute = switch (uri.path) {
      '/book' => '/book',
      final path when path.startsWith('/book/') => '/book',
      final path when path.startsWith('/nikah/') => '/nikah',
      '/' when uri.queryParameters['section'] == 'guide' => '/?section=guide',
      _ => uri.path,
    };
    final index = destinations.indexWhere((item) => item.$1 == selectedRoute);
    final sideInset = MediaQuery.sizeOf(context).width < 360 ? 12.0 : 16.0;
    // The shell reserves the bar's height, keeping page content reachable.
    // Natural-height cells allow Malayalam and accessibility text to wrap.
    return SafeArea(
      top: false,
      minimum: EdgeInsets.fromLTRB(sideInset, 0, sideInset, 12),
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
                    color: AppColors.forest.withValues(alpha: .09),
                    blurRadius: 24,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(36),
                  side: BorderSide(
                    color: AppColors.forest.withValues(alpha: .06),
                  ),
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
                            child: InkWell(
                              borderRadius: BorderRadius.circular(28),
                              key: ValueKey(
                                'bottom-navigation-${destinations[i].$1}',
                              ),
                              onTap: () {
                                final route = destinations[i].$1;
                                if (route == '/book') {
                                  startVisitorBooking(context);
                                } else {
                                  context.go(route);
                                }
                              },
                              child: Container(
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                constraints: const BoxConstraints(
                                  minHeight: 52,
                                ),
                                decoration: BoxDecoration(
                                  color: i == index
                                      ? VisitColors.primary
                                      : null,
                                  borderRadius: BorderRadius.circular(28),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconTheme(
                                      data: IconThemeData(
                                        size: 22,
                                        color: i == index
                                            ? Colors.white
                                            : VisitColors.ink,
                                      ),
                                      child: destinations[i].$1 == '/nikah'
                                          ? const WeddingRingIcon()
                                          : Icon(
                                              i == index
                                                  ? destinations[i].$4
                                                  : destinations[i].$3,
                                            ),
                                    ),
                                    const SizedBox(height: 2),
                                    AppText(
                                      destinations[i].$2,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 10,
                                        height: 1.3,
                                        color: i == index
                                            ? Colors.white
                                            : VisitColors.ink,
                                        fontWeight: FontWeight.w600,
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}
