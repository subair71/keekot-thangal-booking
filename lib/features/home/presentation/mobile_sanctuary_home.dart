import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import 'home_welcome_hero.dart';

import '../../nikah/presentation/nikah_widgets.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../data/sanctuary_content.dart';
import 'home_booking_sheet.dart';
import 'home_notice_banner.dart';
import 'media/sanctuary_video_archive.dart';
import 'sanctuary_heading.dart';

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
  final videos = GlobalKey();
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
  Widget build(BuildContext context) => ListView(
    controller: scroll,
    key: const PageStorageKey('sanctuary-mobile-scroll'),
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
    children: [
      const MobileVisitHero(),
      const SizedBox(height: 12),
      const NikahHomeCard(),
      const SizedBox(height: 12),
      const HomeNoticeBanner(),
      AppText(
        'Before your visit',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 8),
      SurfaceCard(
        padding: 2,
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.confirmation_number_outlined),
              title: const AppText('My visitor pass'),
              subtitle: const AppText('View your next visit and entry details'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/my-bookings'),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: const AppText('Visitor information'),
              subtitle: const AppText('Directions and arrival guidance'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/information'),
            ),
          ],
        ),
      ),
      const _VisitSteps(),
      const SizedBox(height: 18),
      const AppText(
        'Plan a reverent visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for spiritual counsel, guidance, and authentic dua at the sanctified family bungalow.',
      ),
      const SizedBox(height: 18),
      KeyedSubtree(key: videos, child: const SanctuaryVideoArchive()),
    ],
  );
}

class _VisitSteps extends ConsumerStatefulWidget {
  const _VisitSteps();
  @override
  ConsumerState<_VisitSteps> createState() => _VisitStepsState();
}

class _VisitStepsState extends ConsumerState<_VisitSteps> {
  final _selectedProvider = screenValue<int>(0);
  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(_selectedProvider);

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
              onChanged: (value) =>
                  ref.read(_selectedProvider.notifier).set(value),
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
