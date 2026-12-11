import 'home_welcome_hero.dart';
import 'media/sanctuary_video_archive.dart';
import '../../../core/widgets/sanctuary_mobile_shell.dart';

import '../../nikah/presentation/nikah_widgets.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../data/sanctuary_content.dart';
import 'home_booking_sheet.dart';
import 'home_notice_banner.dart';
import '../../../core/widgets/mobile_reference.dart';
import 'sanctuary_heading.dart';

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
  @override
  void initState() {
    super.initState();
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
  Widget build(BuildContext context) => CustomScrollView(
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
        padding: EdgeInsets.fromLTRB(12, 6, 12, 14),
        sliver: SliverToBoxAdapter(child: HomeWelcomeHero(mobile: true)),
      ),
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [HomeNoticeBanner(), NikahHomeCard(), HomePlanTiles()],
          ),
        ),
      ),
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
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText(
                'Before your visit',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              SurfaceCard(
                padding: 2,
                child: Column(
                  children: [
                    MobileInfoRow(
                      Icons.confirmation_number_outlined,
                      'My visitor pass',
                      detail: 'View your next visit and entry details',
                      onTap: () => context.go('/my-bookings'),
                    ),
                    const Divider(height: 1),
                    MobileInfoRow(
                      Icons.location_on_outlined,
                      'Visitor information',
                      detail: 'Directions and arrival guidance',
                      onTap: () => context.go('/information'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Redesign: the four common next steps as tiles under the notice.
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
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xffe3e8e2)),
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
                      ? const Color(0xfff3ead6)
                      : const Color(0xffe8f2ec),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: sand ? const Color(0xff7a5d22) : HomeColors.primary,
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
        'book',
        Icons.calendar_month_outlined,
        'Book a visit',
        'Free entry',
        () => showHomeBookingSheet(context),
      ),
      tile(
        'information',
        Icons.location_on_outlined,
        'Visitor information',
        'Directions and arrival guidance',
        () => context.go('/information'),
      ),
      tile(
        'videos',
        Icons.play_circle_outline,
        'Videos',
        'Sanctuary videos',
        () => context.go('/videos'),
        sand: true,
      ),
      tile(
        'faq',
        Icons.help_outline,
        'FAQ',
        'Frequently Asked Questions',
        () => context.go('/faq'),
        sand: true,
      ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            'Plan your visit',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < tiles.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tiles[i]),
                  const SizedBox(width: 10),
                  Expanded(child: tiles[i + 1]),
                ],
              ),
            ),
          ],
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
                          borderRadius: BorderRadius.circular(7),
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
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          artwork[index],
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
                                fontFamily: 'Noto Sans Malayalam',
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
