import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/premium.dart';
import '../../booking/presentation/visit_notice_dialog.dart';
import 'home_booking_sheet.dart';

class HomeWelcomeHero extends StatelessWidget {
  const HomeWelcomeHero({super.key, this.mobile = false});
  final bool mobile;

  static const _title = 'A peaceful place.\nA heartfelt visit.';
  static const _description =
      'Plan a reverent visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for spiritual counsel, guidance, and authentic dua at the sanctified family bungalow.';

  // Premium redesign: a full-width deep emerald header over the faded
  // illustration, a Malayalam greeting, an ivory and gold serif headline,
  // and a floating visit card with today's hours, Book a visit and the
  // Directions, My pass and Videos shortcuts.
  Widget _mobileHero(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final imageCacheWidth = _heroImageCacheWidth(context);
    final lines = tr(context, _title).split('\n');
    final headline = type.headlineLarge?.copyWith(
      color: SanctuaryPalette.ivory,
      fontWeight: FontWeight.w400,
    );
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: 64,
          child: Material(
            color: SanctuaryDecor.premiumDeep,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(SanctuaryRadius.xl),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Opacity(
                  opacity: .55,
                  child: Image.asset(
                    AppBrand.mobileHeroImage,
                    cacheWidth: imageCacheWidth,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    excludeFromSemantics: true,
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        SanctuaryDecor.premiumHeroTop,
                        SanctuaryDecor.premiumHeroMid,
                        SanctuaryDecor.premiumHeroBottom,
                      ],
                      stops: [0, .4, .84],
                    ),
                  ),
                ),
                const Positioned(
                  right: 16,
                  bottom: 12,
                  child: AppText(
                    'Concept illustration',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: SanctuaryDecor.premiumMist,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'അസ്സലാമു അലൈക്കും',
                      style: TextStyle(
                        fontFamily: AppFonts.malayalam,
                        fontSize: 14,
                        height: 1.4,
                        color: SanctuaryPalette.accentTint,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      header: true,
                      child: Text.rich(
                        TextSpan(
                          text: lines.first,
                          children: [
                            for (final line in lines.skip(1))
                              TextSpan(
                                text: '\n$line',
                                style: const TextStyle(
                                  color: SanctuaryPalette.accentTint,
                                ),
                              ),
                          ],
                        ),
                        style: headline,
                      ),
                    ),
                    const SizedBox(height: 10),
                    AppText(
                      _description,
                      style: type.bodySmall?.copyWith(
                        color: SanctuaryPalette.onDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: SanctuaryDecor.premiumMist,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: AppText(
                            'Chavakkad, Kerala',
                            style: type.labelMedium?.copyWith(
                              color: SanctuaryDecor.premiumMist,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const _PremiumVisitCard(),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (mobile) return _mobileHero(context);
    final imageCacheWidth = _heroImageCacheWidth(context);
    return Material(
      elevation: 3,
      shadowColor: HomeColors.primary.withValues(alpha: .25),
      color: HomeColors.emerald,
      borderRadius: BorderRadius.circular(SanctuaryRadius.xl),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    SanctuaryDecor.heroPanelTop,
                    SanctuaryDecor.heroPanelMid,
                    SanctuaryDecor.heroPanelEnd,
                  ],
                ),
              ),
              child: Image.asset(
                AppBrand.heroImage,
                cacheWidth: imageCacheWidth,
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                excludeFromSemantics: true,
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 320),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 38),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: HomeColors.emerald.withValues(alpha: .85),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      child: AppText(
                        'CHAVAKKAD, KERALA',
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.25,
                          color: HomeColors.sand,
                          letterSpacing: .5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Semantics(
                    header: true,
                    child: const AppText(
                      _title,
                      style: TextStyle(
                        fontFamily: AppFonts.display,
                        fontSize: 48,
                        height: 1.16,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: const AppText(
                      _description,
                      style: TextStyle(
                        color: HomeColors.ivory,
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    key: const ValueKey('home-hero-booking'),
                    onPressed: () => startVisitorBooking(context),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(160, 44),
                      backgroundColor: HomeColors.sand,
                      foregroundColor: HomeColors.primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(SanctuaryRadius.md),
                      ),
                    ),
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: const AppText(
                      'Book a visit',
                      style: TextStyle(fontSize: 15),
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

int _heroImageCacheWidth(BuildContext context) =>
    (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 1920);

class _PremiumVisitCard extends ConsumerWidget {
  const _PremiumVisitCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = Theme.of(context).textTheme;
    final config = ref.watch(configurationProvider).asData?.value;
    // Malayalam labels and large text need the button on its own line.
    final stackBook =
        AppLanguage.of(context) == 'ml' ||
        MediaQuery.textScalerOf(context).scale(1) > 1.15;
    final hours = Column(
      key: config == null ? null : const ValueKey('home-visiting-hours'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          'Visiting hours today',
          style: type.bodySmall?.copyWith(color: HomeColors.muted),
        ),
        if (config != null)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              config.hoursForDate(VisitClock.today()),
              maxLines: 1,
              style: const TextStyle(
                fontFamily: AppFonts.serif,
                fontSize: 20,
                height: 1.25,
                fontWeight: FontWeight.w700,
                color: HomeColors.primary,
              ),
            ),
          ),
        AppText(
          'IST · Booking is free',
          style: type.bodySmall?.copyWith(color: HomeColors.muted),
        ),
      ],
    );
    final book = FilledButton(
      key: const ValueKey('home-hero-booking'),
      onPressed: () => showHomeBookingSheet(context),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        backgroundColor: HomeColors.gold,
        foregroundColor: SanctuaryPalette.onAccent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SanctuaryRadius.md),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: AppText(
              'Book a visit',
              style: type.titleSmall?.copyWith(
                color: SanctuaryPalette.onAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward, size: 16),
        ],
      ),
    );
    Widget shortcut(Key? key, IconData icon, String label, String path) =>
        Expanded(
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
            onTap: () => context.go(path),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22, color: HomeColors.primary),
                  const SizedBox(height: 5),
                  AppText(
                    label,
                    textAlign: TextAlign.center,
                    style: type.labelMedium?.copyWith(
                      color: SanctuaryPalette.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return PremiumCard(
      lifted: true,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stackBook) ...[
            hours,
            const SizedBox(height: 12),
            book,
          ] else
            Row(
              children: [
                Expanded(child: hours),
                const SizedBox(width: 12),
                book,
              ],
            ),
          const Padding(
            padding: EdgeInsets.only(top: 16, bottom: 6),
            child: Divider(height: 1, color: SanctuaryPalette.hairline),
          ),
          Row(
            children: [
              shortcut(
                const ValueKey('home-hero-directions'),
                Icons.near_me_outlined,
                'Directions',
                '/information',
              ),
              shortcut(null, Icons.qr_code_2, 'My pass', '/my-bookings'),
              shortcut(null, Icons.play_circle_outline, 'Videos', '/videos'),
            ],
          ),
        ],
      ),
    );
  }
}
