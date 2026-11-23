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

  static const labelStyle = TextStyle(
    fontSize: 14,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: HomeColors.primary,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maps = sanctuaryMapUri(
      ref.watch(configurationProvider).asData?.value.locationUrl,
    );
    final visit = Material(
      key: const ValueKey('home-booking-open'),
      color: HomeColors.primary,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/brand/maqam-hero-compact.webp'),
            fit: BoxFit.cover,
            alignment: Alignment(.08, 0),
          ),
        ),
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x19052D23), Color(0x33052D23), Color(0xFF072F25)],
              stops: [0, .38, 1],
            ),
          ),
          child: InkWell(
            onTap: () => showHomeBookingSheet(context),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xF5FDFBF7),
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(7),
                      child: Icon(
                        Icons.calendar_month_outlined,
                        size: 17,
                        color: HomeColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 38),
                  AppText(
                    'Plan your visit',
                    style: labelStyle.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    const divider = Divider(
      height: 1,
      thickness: 1,
      indent: 41,
      endIndent: 12,
      color: Color(0xFFE1E6DF),
    );
    final links = Material(
      color: HomeColors.ivory,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFDAE2DA)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ShortcutRow(
            label: 'My Bookings',
            icon: Icons.confirmation_number_outlined,
            onTap: () => context.go('/my-bookings'),
          ),
          divider,
          _ShortcutRow(
            key: const ValueKey('home-get-directions'),
            label: 'Chavakkad, Kerala',
            icon: Icons.location_on_outlined,
            onTap: () => openSanctuaryLink(context, maps),
          ),
          divider,
          BookingShareButton(
            builder: (onShare) => _ShortcutRow(
              label: 'Share booking link',
              icon: Icons.ios_share_outlined,
              onTap: onShare,
            ),
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 292 ||
            MediaQuery.textScalerOf(context).scale(14) > 20) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [visit, links],
          );
        }
        return Table(
          columnWidths: const {
            0: FlexColumnWidth(.42),
            1: FixedColumnWidth(8),
            2: FlexColumnWidth(.58),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.intrinsicHeight,
          children: [
            TableRow(children: [visit, const SizedBox.shrink(), links]),
          ],
        );
      },
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 51),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            Icon(icon, size: 19, color: HomeColors.muted),
            const SizedBox(width: 10),
            Expanded(child: AppText(label, style: _QuickActions.labelStyle)),
          ],
        ),
      ),
    ),
  );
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
