import '../../nikah/application/nikah_launch.dart';
import '../../nikah/presentation/nikah_coming_soon.dart';

import 'home_welcome_hero.dart';
import '../../../core/widgets/sanctuary_mobile_shell.dart';
import '../../nikah/presentation/nikah_widgets.dart';

import 'package:flutter/material.dart';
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

class MobileSanctuaryHome extends StatefulWidget {
  const MobileSanctuaryHome({super.key, this.section});
  final String? section;
  @override
  State<MobileSanctuaryHome> createState() => _MobileSanctuaryHomeState();
}

class _MobileSanctuaryHomeState extends State<MobileSanctuaryHome> {
  final scroll = ScrollController();
  @override
  void initState() {
    super.initState();
    revealSection();
  }

  @override
  void didUpdateWidget(covariant MobileSanctuaryHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.section != oldWidget.section) revealSection();
  }

  void revealSection() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    if (widget.section == 'book') showHomeBookingSheet(context);
    if (widget.section == 'heritage' && scroll.hasClients) scroll.jumpTo(0);
  });

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SanctuaryHeroHeader(key: ValueKey('home-pinned-header')),
      Expanded(
        child: CustomScrollView(
          controller: scroll,
          key: const PageStorageKey('sanctuary-mobile-scroll'),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (MediaQuery.textScalerOf(context).scale(14) > 20)
                      const AppText(
                        AppBrand.name,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    if (MediaQuery.textScalerOf(context).scale(14) > 20)
                      const AppText('Chavakkad, Kerala'),
                    const HomeWelcomeHero(mobile: true),
                    const SizedBox(height: 20),
                    const _QuickActions(),
                    const SizedBox(height: 16),
                    const NikahHomeCard(),
                    const HomeNoticeBanner(),
                    const SizedBox(height: 18),
                    const _VisitSteps(),
                    const SizedBox(height: 24),
                    const MaqamShortsRail(linkToMedia: true),
                    const SizedBox(height: 18),
                    const SanctuaryGateStatus(),
                    const SizedBox(height: 12),
                    const _Location(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _QuickActions extends ConsumerWidget {
  const _QuickActions();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maps = _locationUri(
      ref.watch(configurationProvider).asData?.value.locationUrl,
    );
    final launched = ref.watch(nikahLaunchedProvider);
    final actions = [
      (
        'Book Slot',
        Icons.calendar_month_outlined,
        'home-booking-open',
        () => showHomeBookingSheet(context),
      ),
      (
        'My Pass',
        Icons.badge_outlined,
        'home-pass',
        () => context.go('/my-bookings'),
      ),
      (
        'Nikah',
        Icons.favorite_border_rounded,
        'home-nikah',
        () {
          if (launched) {
            context.go('/nikah');
          } else {
            showNikahComingSoon(context);
          }
        },
      ),
      (
        'Directions',
        Icons.directions_outlined,
        'home-get-directions',
        () => _openLocationLink(context, maps),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            constraints.maxWidth < 280 ||
                MediaQuery.textScalerOf(context).scale(14) > 20
            ? 2
            : 4;
        final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 7.9,
          runSpacing: 8,
          children: [
            for (final item in actions)
              SizedBox(
                key: ValueKey(item.$3),
                width: width,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: item.$4,
                    borderRadius: BorderRadius.circular(16),
                    child: Column(
                      children: [
                        Container(
                          width: 66,
                          height: 64,
                          decoration: BoxDecoration(
                            color: item.$1 == 'Nikah'
                                ? MaqamColors.gold
                                : MaqamColors.sage,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            item.$2,
                            size: 26,
                            color: MaqamColors.forest,
                          ),
                        ),
                        const SizedBox(height: 5),
                        AppText(
                          item.$1,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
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
  final controller = ScrollController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SanctuaryHeading(
          'SEAMLESS PILGRIM PATH',
          '3 Simple Steps to Visit',
          'സന്ദർശനം 3 ലളിതമായ ഘട്ടങ്ങളിൽ',
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth * .86;
            return SingleChildScrollView(
              controller: controller,
              scrollDirection: Axis.horizontal,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    for (var i = 0; i < steps.length; i++)
                      Container(
                        width: width,
                        padding: const EdgeInsets.fromLTRB(16, 10, 12, 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.bottomLeft,
                            end: Alignment.topRight,
                            colors: [
                              MaqamColors.warm,
                              Color(0xFFEBE4D5),
                              Color(0xFFDDCAA3),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '0${i + 1}',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    color: MaqamColors.forest,
                                  ),
                                ),
                                IconButton(
                                  tooltip: MaterialLocalizations.of(context)
                                      .tabLabel(
                                        tabIndex: (i + 1) % steps.length + 1,
                                        tabCount: steps.length,
                                      ),
                                  onPressed: () {
                                    final target =
                                        (((i + 1) % steps.length) *
                                                (width + 12))
                                            .clamp(
                                              0.0,
                                              controller
                                                  .position
                                                  .maxScrollExtent,
                                            )
                                            .toDouble();
                                    if (MediaQuery.disableAnimationsOf(
                                      context,
                                    )) {
                                      controller.jumpTo(target);
                                    } else {
                                      controller.animateTo(
                                        target,
                                        duration: const Duration(
                                          milliseconds: 240,
                                        ),
                                        curve: Curves.easeOut,
                                      );
                                    }
                                  },
                                  icon: Icon(
                                    i == steps.length - 1
                                        ? Icons.first_page
                                        : Icons.arrow_forward,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                            AppText(
                              steps[i].$1,
                              key: ValueKey('visit-step-${i + 1}'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            AppText(steps[i].$2, style: _body),
                            if (AppLanguage.of(context) == 'ml')
                              AppText(steps[i].$3, style: _small),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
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
