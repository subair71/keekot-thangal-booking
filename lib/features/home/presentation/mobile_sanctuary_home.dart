import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import 'home_welcome_hero.dart';
import 'home_ivory_transition.dart';
import '../../../core/widgets/booking_share_button.dart';
import '../../../core/widgets/sanctuary_mobile_shell.dart';
import '../../nikah/presentation/nikah_widgets.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderProxySliver;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../data/sanctuary_content.dart';
import 'home_booking_sheet.dart';
import 'home_notice_banner.dart';
import 'media/sanctuary_video_archive.dart';
import 'sanctuary_heading.dart';
import 'sanctuary_location_card.dart';

const _small = TextStyle(fontSize: 12, height: 1.55);
const _body = TextStyle(fontSize: 14, height: 1.6);

/// Mobile composition follows the supplied Stitch screenshot. The existing
/// desktop home and all authentication/booking routes remain independently intact.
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
  final anchors = {'heritage': GlobalKey(), 'videos': GlobalKey()};
  @override
  void initState() {
    super.initState();
    scroll.addListener(updateHeader);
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
    super.dispose();
  }

  void updateHeader() {
    final height = expandedHeader.currentContext?.size?.height;
    if (!scroll.hasClients || height == null) return;
    final threshold = (height - MediaQuery.paddingOf(context).top).clamp(
      24.0,
      height,
    );
    collapse.value = ((scroll.offset - threshold + 52) / 40).clamp(0.0, 1.0);
  }

  void reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !scroll.hasClients) return;
    updateHeader();
    if (widget.section == 'book') {
      showHomeBookingSheet(context);
      return;
    }
    final target = anchors[widget.section]?.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  });

  Widget header(bool compact) => ValueListenableBuilder<double>(
    valueListenable: collapse,
    child: SanctuaryHeroHeader(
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
  Widget section(String name, Widget child) =>
      KeyedSubtree(key: anchors[name], child: child);
  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              section('heritage', HomeWelcomeHero(header: header(false))),
              const HomeIvoryTransition(),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  MediaQuery.paddingOf(context).bottom + 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const NikahHomeCard(),
                    const SizedBox(height: 18),
                    const _QuickActions(),
                    const SizedBox(height: 18),
                    const HomeNoticeBanner(),
                    const _VisitSteps(),
                    const SizedBox(height: 24),
                    section('videos', const SanctuaryVideoArchive()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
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

class _QuickActions extends ConsumerWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maps = sanctuaryMapUri(
      ref.watch(configurationProvider).asData?.value.locationUrl,
    );
    final tiles = [
      _ActionTile(
        key: const ValueKey('home-booking-open'),
        label: 'Plan your visit',
        icon: Icons.calendar_month_outlined,
        surface: HomeColors.emerald,
        iconSurface: const Color(0xFF24745E),
        featured: true,
        onTap: () => showHomeBookingSheet(context),
      ),
      _ActionTile(
        label: 'My Bookings',
        icon: Icons.menu_book_outlined,
        surface: const Color(0xFFE6F0E3),
        iconSurface: const Color(0xFFD5E6D1),
        onTap: () => context.go('/my-bookings'),
      ),
      _ActionTile(
        key: const ValueKey('home-get-directions'),
        label: 'Chavakkad, Kerala',
        icon: Icons.location_on_outlined,
        surface: const Color(0xFFFBF7EF),
        iconSurface: const Color(0xFFF1E9D9),
        iconColor: AppColors.goldText,
        onTap: () => openSanctuaryLink(context, maps),
      ),
      BookingShareButton(
        builder: (onShare) => _ActionTile(
          label: 'Share booking link',
          icon: Icons.share_outlined,
          surface: const Color(0xFFF1F6F1),
          iconSurface: const Color(0xFFE1ECE1),
          onTap: onShare,
        ),
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final single =
            c.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(14) > 23;
        if (single) {
          return Column(
            spacing: 8,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: tiles,
          );
        }
        return Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.intrinsicHeight,
          columnWidths: const {1: FixedColumnWidth(8)},
          children: [
            TableRow(children: [tiles[0], const SizedBox.shrink(), tiles[1]]),
            const TableRow(
              children: [
                SizedBox(height: 8),
                SizedBox.shrink(),
                SizedBox.shrink(),
              ],
            ),
            TableRow(children: [tiles[2], const SizedBox.shrink(), tiles[3]]),
          ],
        );
      },
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    super.key,
    required this.label,
    required this.icon,
    required this.surface,
    required this.iconSurface,
    this.iconColor = HomeColors.primary,
    this.featured = false,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color surface, iconSurface, iconColor;
  final bool featured;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
      side: BorderSide(color: iconColor.withValues(alpha: .14)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Ink(
      decoration: BoxDecoration(
        gradient: featured
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF05654B), HomeColors.primary],
              )
            : null,
      ),
      child: CustomPaint(
        painter: featured ? const _VisitArchPainter() : null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: iconSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SizedBox.square(
                    dimension: 32,
                    child: Icon(
                      icon,
                      size: 21,
                      color: featured ? Colors.white : iconColor,
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                AppText(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: featured ? Colors.white : HomeColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _VisitArchPainter extends CustomPainter {
  const _VisitArchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = const Color(0x44D6DEC3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    final center = size.width - 16;
    for (final radius in [34.0, 25.0, 16.0]) {
      final shoulder = size.height - radius;
      final arch = Path()
        ..moveTo(center - radius, size.height)
        ..lineTo(center - radius, shoulder)
        ..quadraticBezierTo(
          center - radius,
          shoulder - radius * .45,
          center,
          shoulder - radius,
        )
        ..quadraticBezierTo(
          center + radius,
          shoulder - radius * .45,
          center + radius,
          shoulder,
        )
        ..lineTo(center + radius, size.height);
      canvas.drawPath(arch, stroke);
    }
  }

  @override
  bool shouldRepaint(_VisitArchPainter oldDelegate) => false;
}

class _VisitSteps extends ConsumerStatefulWidget {
  const _VisitSteps();
  @override
  ConsumerState<_VisitSteps> createState() => _VisitStepsState();
}

class _VisitStepsState extends ConsumerState<_VisitSteps> {
  int selected = 0;
  @override
  Widget build(BuildContext context) {
    final duration = ref
        .watch(configurationProvider)
        .asData
        ?.value
        .slotDurationMinutes;
    final steps = [
      (
        duration == null
            ? 'Select Date & Visit Slot'
            : 'Select Date & $duration-Minute Slot',
        'Choose your preferred date and convenient time window. Each pilgrim family receives dedicated consultation without crowd pressure.',
        'സൗകര്യപ്രദമായ തീയതിയും സമയവും തിരഞ്ഞെടുക്കുക',
      ),
      (
        'Quick Mobile Verification',
        'Enter your mobile number to receive an OTP. No personal document uploads or fee payments are ever required.',
        'മൊബൈൽ നമ്പർ നൽകി വേരിഫിക്കേഷൻ പൂർത്തിയാക്കുക',
      ),
      (
        'Receive Digital Entry Pass',
        'Your high-contrast QR entry pass is generated after confirmation for scanning at the Khadim desk. Save the PDF to your phone.',
        'ഡിജിറ്റൽ ക്യുആർ പാസ് ഗേറ്റിൽ കാണിക്കുക',
      ),
    ];
    final step = steps[selected];
    return DecoratedBox(
      decoration: HomeColors.card(accented: true),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SanctuaryHeading(
              'SEAMLESS PILGRIM PATH',
              '3 Simple Steps to Visit',
              'സന്ദർശനം 3 ലളിതമായ ഘട്ടങ്ങളിൽ',
            ),
            const SizedBox(height: 16),
            MaqamSegments<int>(
              value: selected,
              onChanged: (value) => setState(() => selected = value),
              children: {
                for (var i = 0; i < steps.length; i++)
                  i: AppText(
                    const ['01 · Time', '02 · OTP', '03 · Pass'][i],
                    key: ValueKey('visit-step-${i + 1}'),
                    semanticsLabel: steps[i].$1,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, height: 1.35),
                  ),
              },
            ),
            const SizedBox(height: 14),
            Semantics(
              liveRegion: true,
              child: AppText(
                step.$1,
                style: _body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: HomeColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            AppText(step.$2, style: _small),
            if (AppLanguage.of(context) == 'ml')
              AppText(step.$3, style: _small),
          ],
        ),
      ),
    );
  }
}

class RemembranceProgrammes extends ConsumerWidget {
  const RemembranceProgrammes({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => SurfaceCard(
    color: AppColors.forest,
    padding: 16,
    borderColor: Colors.transparent,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SanctuaryHeading(
          'SPIRITUAL CALENDAR',
          'Programmes & Gatherings',
          'ആത്മീയ സംഗമങ്ങളുടെ വിവരങ്ങൾ',
          dark: true,
        ),
        const SizedBox(height: 14),
        for (final p in ref.watch(sanctuaryContentProvider).programmes)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.ivory.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    AppText(
                      p.$1,
                      style: _small.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.mintStrong,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.mintStrong,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: AppText(
                        p.$3,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (AppLanguage.of(context) == 'ml')
                  AppText(
                    p.$2,
                    style: _small.copyWith(
                      fontFamily: 'Noto Sans Malayalam',
                      fontSize: 10,
                      color: AppColors.mintStrong,
                    ),
                  ),
                const SizedBox(height: 6),
                AppText(
                  p.$4,
                  style: _small.copyWith(
                    color: AppColors.ivory,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                AppText(p.$5, style: _small.copyWith(color: AppColors.ivory)),
              ],
            ),
          ),
      ],
    ),
  );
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
