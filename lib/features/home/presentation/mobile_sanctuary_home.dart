import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import 'home_welcome_hero.dart';
import '../../../core/widgets/booking_share_button.dart';
import '../../../core/widgets/sanctuary_mobile_shell.dart';
import '../../nikah/presentation/nikah_widgets.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderProxySliver;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../data/sanctuary_content.dart';
import 'home_booking_sheet.dart';
import 'home_notice_banner.dart';
import 'media/sanctuary_video_archive.dart';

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
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  MediaQuery.paddingOf(context).bottom + 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const HomeNoticeBanner(),
                    const NikahHomeCard(),
                    const SizedBox(height: 24),
                    const _QuickActions(),
                    const SizedBox(height: 8),
                    const SanctuaryGateStatus(),
                    const SizedBox(height: 24),
                    const _VisitSteps(),
                    const SizedBox(height: 24),
                    section('videos', const SanctuaryVideoArchive()),
                    const SizedBox(height: 24),
                    const _Location(),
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
    final maps = _locationUri(
      ref.watch(configurationProvider).asData?.value.locationUrl,
    );
    final tiles = [
      _ActionTile(
        key: const ValueKey('home-booking-open'),
        title: 'Reserve a Visit Slot',
        subtitle: 'Plan your visit',
        icon: Icons.event_available_outlined,
        background: HomeColors.primary,
        foreground: HomeColors.sand,
        onTap: () => showHomeBookingSheet(context),
      ),
      _ActionTile(
        title: 'Keep your pass ready',
        subtitle: 'My Bookings',
        icon: Icons.qr_code_2,
        background: HomeColors.selected,
        onTap: () => context.go('/my-bookings'),
      ),
      _ActionTile(
        title: 'Get directions',
        subtitle: 'Chavakkad, Kerala',
        icon: Icons.near_me_outlined,
        background: HomeColors.ivory,
        onTap: () => _openLocationLink(context, maps),
      ),
      BookingShareButton(
        builder: (onShare) => _ActionTile(
          title: 'Share booking link',
          icon: Icons.share_outlined,
          background: HomeColors.page,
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
    required this.title,
    this.subtitle,
    required this.icon,
    required this.background,
    this.foreground = HomeColors.primary,
    required this.onTap,
  });
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color background, foreground;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: HomeColors.card(),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: background,
                foregroundColor: foreground,
                child: Icon(icon, size: 20),
              ),
              const SizedBox(height: 8),
              AppText(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: HomeColors.primary,
                ),
              ),
              if (subtitle != null)
                AppText(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: HomeColors.muted,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class SanctuaryHeading extends StatelessWidget {
  const SanctuaryHeading(
    this.eyebrow,
    this.title,
    this.subtitle, {
    super.key,
    this.dark = false,
    this.center = false,
    this.showSubtitleInEnglish = false,
  });
  final String eyebrow, title, subtitle;
  final bool dark, center, showSubtitleInEnglish;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    children: [
      AppText(
        eyebrow,
        textAlign: center ? TextAlign.center : null,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
          color: dark ? AppColors.mintStrong : AppColors.secondary,
        ),
      ),
      const SizedBox(height: 4),
      Semantics(
        header: true,
        child: AppText(
          title,
          textAlign: center ? TextAlign.center : null,
          style: TextStyle(
            fontFamily: 'Playfair Display',
            fontSize: 26,
            height: 1.3,
            color: dark ? AppColors.ivory : AppColors.primary,
          ),
        ),
      ),
      if (subtitle.isNotEmpty &&
          (showSubtitleInEnglish || AppLanguage.of(context) == 'ml'))
        AppText(
          subtitle,
          textAlign: center ? TextAlign.center : null,
          style: TextStyle(
            fontFamily: AppLanguage.of(context) == 'ml'
                ? 'Noto Sans Malayalam'
                : 'Plus Jakarta Sans',
            fontSize: 12,
            height: 1.65,
            color: dark ? AppColors.mintStrong : AppColors.muted,
          ),
        ),
    ],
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

Uri _locationUri(String? url) {
  final configured = Uri.tryParse(url ?? '');
  return configured != null && ['https', 'http'].contains(configured.scheme)
      ? configured
      : Uri.parse('https://maps.app.goo.gl/EeBuXUcd7LHgeig17?g_st=ic');
}

Future<void> _openLocationLink(BuildContext context, Uri uri) async {
  try {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        context.mounted) {
      showMessage(context, 'Unable to open this link. Please try again.');
    }
  } catch (_) {
    if (context.mounted) {
      showMessage(context, 'Unable to open this link. Please try again.');
    }
  }
}

class _Location extends ConsumerWidget {
  const _Location();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = _locationUri(
      ref.watch(configurationProvider).asData?.value.locationUrl,
    );
    final content = ref.watch(sanctuaryContentProvider);
    return DecoratedBox(
      decoration: HomeColors.card(),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    'assets/brand/stitch/map.jpg',
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SanctuaryHeading(
                        'SANCTUARY LOCATION',
                        'Keekkott Bungalow',
                        '',
                      ),
                      AppText(
                        'Chavakkad, Thrissur District, Kerala 680506, India.',
                        style: _small,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _openLocationLink(context, location),
                icon: const Icon(Icons.near_me_outlined, size: 18),
                label: const AppText('Open in Google Maps'),
              ),
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => _openLocationLink(
                context,
                Uri(scheme: 'mailto', path: content.email),
              ),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
              ),
              child: Row(
                children: [
                  const Icon(Icons.mail_outline, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(content.email, style: _small)),
                ],
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.support_agent,
                  size: 18,
                  color: AppColors.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppText(content.assistanceHours, style: _small),
                ),
              ],
            ),
            TextButton(
              onPressed: () => context.go('/contact'),
              child: const AppText('Contact us'),
            ),
          ],
        ),
      ),
    );
  }
}
