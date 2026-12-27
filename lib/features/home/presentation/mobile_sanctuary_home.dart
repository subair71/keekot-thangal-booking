import 'home_welcome_hero.dart';
import 'media/sanctuary_video_archive.dart';
import '../../../core/widgets/sanctuary_mobile_shell.dart';
import '../../nikah/presentation/nikah_widgets.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../../../core/widgets/premium.dart';
import '../data/sanctuary_content.dart';
import 'home_booking_sheet.dart';
import 'home_notice_banner.dart';
import 'sanctuary_heading.dart';
import '../../../core/widgets/image_sizing.dart';

const _small = TextStyle(fontSize: 12, height: 1.55);

/// The public-site hero leads into the mobile visitor shortcuts.
class MobileSanctuaryHome extends ConsumerStatefulWidget {
  const MobileSanctuaryHome({super.key, this.section});
  final String? section;
  @override
  ConsumerState<MobileSanctuaryHome> createState() =>
      _MobileSanctuaryHomeState();
}

class _MobileSanctuaryHomeState extends ConsumerState<MobileSanctuaryHome> {
  final scroll = ScrollController();
  bool archiveReached = false;

  /// Shows the floating Book a visit button once the hero's own button has
  /// scrolled away, so booking stays one tap away anywhere on the page.
  final stickyBooking = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    scroll.addListener(
      () => stickyBooking.value = scroll.hasClients && scroll.offset > 420,
    );
    reveal();
  }

  @override
  void didUpdateWidget(covariant MobileSanctuaryHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.section != oldWidget.section) reveal();
  }

  @override
  void dispose() {
    scroll.dispose();
    stickyBooking.dispose();
    super.dispose();
  }

  void reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    if (widget.section == 'book') {
      showHomeBookingSheet(context);
    }
    if (widget.section == 'videos') context.replace('/videos');
  });
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      _content(context),
      Positioned(
        left: 16,
        right: 16,
        bottom: 12,
        child: ValueListenableBuilder<bool>(
          valueListenable: stickyBooking,
          builder: (context, show, _) =>
              show ? const _StickyBookingButton() : const SizedBox.shrink(),
        ),
      ),
    ],
  );

  Widget _content(BuildContext context) => CustomScrollView(
    controller: scroll,
    key: const PageStorageKey('sanctuary-mobile-scroll'),
    slivers: [
      // Let the masthead scroll away when enlarged text leaves little room
      // between it and the bottom navigation.
      if (MediaQuery.sizeOf(context).height < 720 &&
          MediaQuery.textScalerOf(context).scale(14) > 21)
        const SliverToBoxAdapter(child: SanctuaryAppBar(home: true))
      else
        const PinnedHeaderSliver(
          child: SanctuaryAppBar(
            home: true,
            key: ValueKey('home-pinned-header'),
          ),
        ),
      const SliverPadding(
        padding: EdgeInsets.only(bottom: 16),
        sliver: SliverToBoxAdapter(child: HomeWelcomeHero(mobile: true)),
      ),
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HomeNextVisitCard(),
              HomeNoticeBanner(),
              NikahHomeCard(),
            ],
          ),
        ),
      ),
      const SliverToBoxAdapter(child: HomeRemembranceCarousel()),
      SliverLayoutBuilder(
        builder: (context, constraints) {
          // Defer thumbnail requests until the home archive reaches the viewport.
          if (constraints.remainingPaintExtent > 0) archiveReached = true;
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: archiveReached
                  ? const SanctuaryVideoArchive()
                  : const SanctuaryVideoArchive(loadThumbnails: false),
            ),
          );
        },
      ),
      SliverToBoxAdapter(
        child: Padding(
          // Leaves room for the floating Book a visit button.
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 88),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText(
                'Before your visit',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const HomePlanTiles(),
            ],
          ),
        ),
      ),
    ],
  );
}

class _StickyBookingButton extends StatelessWidget {
  const _StickyBookingButton();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      borderRadius: BorderRadius.all(Radius.circular(SanctuaryRadius.md)),
      boxShadow: [
        BoxShadow(
          color: SanctuaryDecor.heroTextShadow,
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: FilledButton.icon(
      key: const ValueKey('home-sticky-booking'),
      onPressed: () => showHomeBookingSheet(context),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        backgroundColor: HomeColors.gold,
        foregroundColor: SanctuaryPalette.onAccent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SanctuaryRadius.md),
        ),
      ),
      icon: const Icon(Icons.event_available_outlined),
      label: AppText(
        'Book a visit',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: SanctuaryPalette.onAccent,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

/// Today's visiting hours from the configuration the home page already
/// loads; no extra request.
class HomeVisitingHours extends ConsumerWidget {
  const HomeVisitingHours({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(configurationProvider).asData?.value;
    if (config == null) return const SizedBox.shrink();
    return Padding(
      key: const ValueKey('home-visiting-hours'),
      padding: const EdgeInsets.only(bottom: 12),
      // Premium redesign: a lifted white card with the hours in serif.
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(SanctuaryRadius.xl),
          boxShadow: const [
            BoxShadow(
              color: SanctuaryDecor.premiumCardShadow,
              blurRadius: 36,
              spreadRadius: -14,
              offset: Offset(0, 16),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: SanctuaryPalette.sandTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.schedule_outlined,
                  color: SanctuaryPalette.goldText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      'Visiting hours',
                      style: _small.copyWith(color: HomeColors.muted),
                    ),
                    Text(
                      config.hoursForDate(VisitClock.today()),
                      style: const TextStyle(
                        fontFamily: AppFonts.serif,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: HomeColors.primary,
                      ),
                    ),
                    AppText(
                      'All visit times are in India Standard Time.',
                      style: _small.copyWith(color: HomeColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Redesign: the signed-in visitor's next confirmed visit, one tap from
/// the pass. Hidden when there is no upcoming booking.
class HomeNextVisitCard extends ConsumerWidget {
  const HomeNextVisitCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookings = ref.watch(myBookingsProvider).asData?.value ?? const [];
    final upcoming = bookings.where((b) => b.upcoming).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    if (upcoming.isEmpty) return const SizedBox.shrink();
    final next = upcoming.first;
    final people =
        '${next.visitors} ${tr(context, next.visitors == 1 ? 'visitor' : 'visitors')}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: HomeColors.primary,
        borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('home-next-visit'),
          onTap: () => context.go('/booking/${next.id}'),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(SanctuaryRadius.md),
                  ),
                  child: const Icon(
                    Icons.qr_code_2,
                    size: 32,
                    color: HomeColors.primary,
                  ),
                ),
                // The stub tears off here, as on the pass itself.
                const TicketEdge(
                  axis: Axis.vertical,
                  color: SanctuaryDecor.homeChipLine,
                  space: 16,
                  extent: 52,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppText(
                        'Your next visit',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: HomeColors.gold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${VisitClock.dayLabel(next.visitDate)} · '
                        '${VisitClock.timeLabel(next.startTime)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$people · ${next.reference}',
                        style: const TextStyle(
                          color: SanctuaryDecor.homeChipLine,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Tooltip(
                  message: tr(context, 'Open pass'),
                  child: const Icon(Icons.chevron_right, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Redesign: Before your visit as two tiles, pass and visitor information.
class HomePlanTiles extends StatelessWidget {
  const HomePlanTiles({super.key});
  @override
  Widget build(BuildContext context) {
    Widget tile(
      String key,
      IconData icon,
      String title,
      String detail,
      VoidCallback onTap, {
      bool sand = false,
    }) => Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
        side: const BorderSide(color: SanctuaryPalette.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('home-plan-$key'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: sand
                      ? SanctuaryPalette.sandTint
                      : SanctuaryPalette.selected,
                  borderRadius: BorderRadius.circular(SanctuaryRadius.md),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: sand ? SanctuaryPalette.goldText : HomeColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              AppText(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 2),
              AppText(detail, style: _small.copyWith(color: HomeColors.muted)),
            ],
          ),
        ),
      ),
    );
    final tiles = [
      tile(
        'pass',
        Icons.qr_code_2,
        'My visitor pass',
        'View your next visit and entry details',
        () => context.go('/my-bookings'),
      ),
      tile(
        'information',
        Icons.location_on_outlined,
        'Visitor information',
        'Directions and arrival guidance',
        () => context.go('/information'),
        sand: true,
      ),
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: tiles[0]),
          const SizedBox(width: 10),
          Expanded(child: tiles[1]),
        ],
      ),
    );
  }
}

class RemembranceProgrammes extends ConsumerWidget {
  const RemembranceProgrammes({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programmes = ref.watch(sanctuaryContentProvider).programmes;
    const artwork = [
      'assets/brand/programme-dhikr-thumbnail.webp',
      'assets/brand/programme-mawlid-thumbnail.webp',
      'assets/brand/programme-annual-thumbnail.webp',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading('Remembrance', eyebrow: 'Spiritual gatherings'),
        for (final (index, item) in programmes.indexed)
          if (index > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: SurfaceCard(
                padding: 0,
                child: ExpansionTile(
                  leading: index < artwork.length
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(
                            SanctuaryRadius.sm,
                          ),
                          child: Image.asset(
                            artwork[index],
                            cacheHeight:
                                (40 * MediaQuery.devicePixelRatioOf(context))
                                    .ceil()
                                    .clamp(1, 360),
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                          ),
                        )
                      : null,
                  title: AppText(item.$1),
                  subtitle: AppText(item.$3),
                  childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (AppLanguage.of(context) == 'ml') Text(item.$2),
                    AppText(item.$4),
                    AppText(item.$5),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (index < artwork.length)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(SanctuaryRadius.sm),
                        child: Image.asset(
                          artwork[index],
                          cacheWidth: screenImageCacheWidth(
                            context,
                            fraction: index == 0 ? .9 : .5,
                          ),
                          height: index == 0 ? 142 : 88,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(height: 10),
                    AppText(
                      item.$3,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    AppText(
                      item.$1,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (AppLanguage.of(context) == 'ml') Text(item.$2),
                    AppText(item.$4),
                    AppText(item.$5),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class VisitingEtiquetteGrid extends StatelessWidget {
  const VisitingEtiquetteGrid({super.key});
  @override
  Widget build(BuildContext context) {
    const rules = [
      (
        Icons.checkroom_outlined,
        'Modest Attire',
        'Please dress modestly in accordance with spiritual sanctuary custom.',
        'മാന്യമായ വസ്ത്രധാരണം',
      ),
      (
        Icons.phonelink_ring_outlined,
        'Silent Phones',
        'Keep phones on silent or switched off inside the inner chambers.',
        'ഫോൺ സൈലന്റാക്കുക',
      ),
      (
        Icons.badge_outlined,
        'Pass Ready',
        'Keep digital QR pass accessible on your screen at the main gate.',
        'ക്യുആർ പാസ് കാണിക്കുക',
      ),
      (
        Icons.volunteer_activism_outlined,
        'Free Booking',
        'Booking is completely free.',
        'പൂർണ്ണമായും സൗജന്യം',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SanctuaryHeading(
          'REVERENCE & PEACE',
          'Visiting Etiquette',
          'സന്ദർശകർ ശ്രദ്ധിക്കേണ്ട മര്യാദകൾ',
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            final cols = MediaQuery.textScalerOf(context).scale(1) > 1.3
                ? 1
                : 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final r in rules)
                  SizedBox(
                    width: (c.maxWidth - (cols - 1) * 10) / cols,
                    child: SurfaceCard(
                      color: AppColors.cream,
                      padding: 12,
                      borderColor: Colors.transparent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: AppColors.disabled,
                            child: Icon(
                              r.$1,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          AppText(
                            r.$2,
                            style: _small.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                          AppText(r.$3, style: _small.copyWith(fontSize: 11)),
                          const SizedBox(height: 5),
                          if (AppLanguage.of(context) == 'ml')
                            AppText(
                              r.$4,
                              style: _small.copyWith(
                                fontFamily: AppFonts.malayalam,
                                fontSize: 10,
                                color: AppColors.secondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Premium redesign: a short horizontal row of the remembrance gatherings
/// on home, each opening the full Remembrance section.
class HomeRemembranceCarousel extends ConsumerWidget {
  const HomeRemembranceCarousel({super.key});

  static const _looks = [
    (
      SanctuaryDecor.premiumDeep,
      SanctuaryPalette.ivory,
      SanctuaryPalette.accentTint,
    ),
    (SanctuaryPalette.sandTint, HomeColors.primary, SanctuaryPalette.goldText),
    (SanctuaryPalette.selected, HomeColors.primary, HomeColors.primary),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programmes = ref.watch(sanctuaryContentProvider).programmes;
    void open() => context.go('/?section=remembrance');
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Expanded(
                  child: AppText(
                    'Remembrance',
                    style: TextStyle(
                      fontFamily: AppFonts.serif,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: HomeColors.primary,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('home-remembrance-all'),
                  tooltip: tr(context, 'Remembrance'),
                  onPressed: open,
                  icon: const Icon(
                    Icons.arrow_forward,
                    color: SanctuaryPalette.goldText,
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, item) in programmes.indexed)
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        end: index == programmes.length - 1 ? 0 : 10,
                      ),
                      child: Builder(
                        builder: (context) {
                          final (paper, ink, tag) =
                              _looks[index % _looks.length];
                          return SizedBox(
                            width: 176,
                            child: Material(
                              color: paper,
                              borderRadius: BorderRadius.circular(
                                SanctuaryRadius.lg,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: open,
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        item.$3,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: tag,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      AppText(
                                        item.$1,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: AppFonts.serif,
                                          fontSize: 17,
                                          height: 1.15,
                                          fontWeight: FontWeight.w700,
                                          color: ink,
                                        ),
                                      ),
                                      Text(
                                        item.$2,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: AppFonts.malayalam,
                                          fontSize: 11,
                                          color: tag,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
