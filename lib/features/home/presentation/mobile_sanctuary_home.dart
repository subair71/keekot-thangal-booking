import 'home_ivory_transition.dart';
import 'home_welcome_hero.dart';
import 'media/sanctuary_video_archive.dart';
import '../../../core/widgets/sanctuary_mobile_shell.dart';

import '../../nikah/presentation/nikah_widgets.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderProxySliver;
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
  final expandedHeader = GlobalKey();
  final collapse = ValueNotifier(0.0);
  final heroVisible = ValueNotifier(true);
  final hero = GlobalKey();
  bool headerUpdatePending = false;
  bool archiveReached = false;
  @override
  void initState() {
    super.initState();
    scroll.addListener(scheduleHeaderUpdate);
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
    collapse.dispose();
    heroVisible.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    scheduleHeaderUpdate();
  }

  // Text scale, language and keyboard changes can resize the header while
  // a scroll event is being delivered. Measure the new frame after layout.
  void scheduleHeaderUpdate() {
    if (headerUpdatePending) return;
    headerUpdatePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      headerUpdatePending = false;
      if (mounted) updateHeader();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void updateHeader() {
    final height = expandedHeader.currentContext?.size?.height;
    if (!scroll.hasClients || height == null) return;
    final heroHeight = hero.currentContext?.size?.height;
    if (heroHeight != null) heroVisible.value = scroll.offset < heroHeight;
    final threshold = (height - MediaQuery.paddingOf(context).top).clamp(
      24.0,
      height,
    );
    collapse.value = ((scroll.offset - threshold + 52) / 40).clamp(0.0, 1.0);
  }

  void reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    updateHeader();
    if (widget.section == 'book') {
      showHomeBookingSheet(context);
    }
    if (widget.section == 'videos') context.replace('/videos');
  });
  Widget header(bool compact) => ValueListenableBuilder<double>(
    valueListenable: collapse,
    child: SanctuaryAppBar(
      key: compact ? const ValueKey('home-pinned-header') : expandedHeader,
      compact: compact,
    ),
    builder: (context, progress, child) {
      final opacity = compact ? progress : 1 - progress;
      final active = compact == (progress >= .35);
      return IndexedStack(
        index: opacity == 0 ? 0 : 1,
        sizing: StackFit.passthrough,
        children: [
          const SizedBox.shrink(),
          ExcludeFocus(
            excluding: !active,
            child: ExcludeSemantics(
              excluding: !active,
              child: IgnorePointer(
                ignoring: !active,
                child: compact
                    ? ClipRect(
                        child: FractionalTranslation(
                          translation: Offset(
                            0,
                            Curves.easeOutCubic.transform(progress) - 1,
                          ),
                          child: child,
                        ),
                      )
                    : Opacity(opacity: opacity, child: child),
              ),
            ),
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => CustomScrollView(
    controller: scroll,
    key: const PageStorageKey('sanctuary-mobile-scroll'),
    slivers: [
      ValueListenableBuilder<double>(
        valueListenable: collapse,
        child: PinnedHeaderSliver(child: header(true)),
        builder: (_, progress, child) => _PinnedOverlay(
          fraction: Curves.easeOutCubic.transform(progress),
          child: child!,
        ),
      ),
      SliverToBoxAdapter(
        child: ValueListenableBuilder<bool>(
          key: hero,
          valueListenable: heroVisible,
          child: HomeWelcomeHero(header: header(false)),
          builder: (_, visible, child) =>
              TickerMode(enabled: visible, child: child!),
        ),
      ),
      SliverToBoxAdapter(
        child: Stack(
          children: [
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(child: HomeIvoryTransition()),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 30, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NikahHomeCard(),
                  SizedBox(height: 12),
                  HomeNoticeBanner(),
                ],
              ),
            ),
          ],
        ),
      ),
      SliverLayoutBuilder(
        builder: (context, constraints) {
          // Defer thumbnail requests until the home archive reaches the viewport.
          if (constraints.remainingPaintExtent > 0) archiveReached = true;
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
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

/// A pinned bar over the photograph takes no space in the scrolling column.
/// Only its visible portion may obscure the semantics of the hero underneath.
/// Its full height still offsets anchor and focus targets further down the page.
class _PinnedOverlay extends SingleChildRenderObjectWidget {
  const _PinnedOverlay({required this.fraction, required super.child});
  final double fraction;
  @override
  _RenderPinnedOverlay createRenderObject(BuildContext context) =>
      _RenderPinnedOverlay(fraction);
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPinnedOverlay renderObject,
  ) {
    renderObject.fraction = fraction;
  }
}

class _RenderPinnedOverlay extends RenderProxySliver {
  _RenderPinnedOverlay(this._fraction);
  double _fraction;
  set fraction(double value) {
    if (_fraction == value) return;
    _fraction = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    super.performLayout();
    final bar = child!.geometry!;
    final visible = bar.paintExtent * _fraction;
    geometry = bar.copyWith(
      scrollExtent: 0,
      layoutExtent: 0,
      cacheExtent: 0,
      paintExtent: visible,
      hitTestExtent: visible,
      visible: visible > 0,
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
