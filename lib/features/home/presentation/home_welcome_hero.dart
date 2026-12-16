import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../booking/presentation/visit_notice_dialog.dart';
import 'home_booking_sheet.dart';

class HomeWelcomeHero extends StatelessWidget {
  const HomeWelcomeHero({super.key, this.mobile = false});
  final bool mobile;

  static const _title = 'A peaceful place.\nA heartfelt visit.';
  static const _description =
      'Plan a reverent visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for spiritual counsel, guidance, and authentic dua at the sanctified family bungalow.';

  // Redesign: a full-photo card with the copy and actions laid over a
  // deepening green fade, Book a visit in gold beside Directions.
  Widget _mobileHero(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final imageCacheWidth = _heroImageCacheWidth(context);
    // Malayalam labels and large text wrap the side-by-side buttons onto two
    // lines; stack them full width instead.
    final stackActions =
        AppLanguage.of(context) == 'ml' ||
        MediaQuery.textScalerOf(context).scale(1) > 1.15;
    final book = FilledButton(
      key: const ValueKey('home-hero-booking'),
      onPressed: () => showHomeBookingSheet(context),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        backgroundColor: HomeColors.gold,
        foregroundColor: SanctuaryPalette.onAccent,
        elevation: 6,
        shadowColor: SanctuaryDecor.premiumGoldShadow,
        shape: const StadiumBorder(),
      ),
      child: AppText(
        'Book a visit',
        style: type.titleMedium?.copyWith(
          color: SanctuaryPalette.onAccent,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final directions = OutlinedButton.icon(
      key: const ValueKey('home-hero-directions'),
      onPressed: () => context.go('/information'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        foregroundColor: SanctuaryPalette.accentTint,
        // The mobile theme fills outlined buttons white, which
        // hid this white label on the dark hero.
        backgroundColor: Colors.transparent,
        side: BorderSide(
          color: SanctuaryPalette.accentTint.withValues(alpha: .55),
        ),
        shape: const StadiumBorder(),
      ),
      icon: const Icon(Icons.location_on_outlined, size: 16),
      label: const AppText('Directions'),
    );
    // Premium redesign: deep emerald card, illustration under a stronger
    // fade, ivory serif headline and gold accents.
    return Material(
      color: SanctuaryDecor.premiumDeep,
      elevation: 8,
      shadowColor: SanctuaryDecor.premiumHeaderShadow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              AppBrand.mobileHeroImage,
              cacheWidth: imageCacheWidth,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              excludeFromSemantics: true,
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    SanctuaryDecor.heroScrimMid,
                    SanctuaryDecor.heroScrimTop,
                    SanctuaryDecor.heroScrimBottom,
                  ],
                  stops: [0, .32, .72],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 78, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .18),
                    border: Border.all(
                      color: SanctuaryPalette.accentTint.withValues(alpha: .4),
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: HomeColors.sand,
                          size: 14,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: AppText(
                            'Chavakkad, Kerala',
                            style: type.labelMedium?.copyWith(
                              color: HomeColors.sand,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Semantics(
                  header: true,
                  child: AppText(
                    _title,
                    style: type.headlineLarge?.copyWith(
                      color: SanctuaryPalette.ivory,
                      shadows: const [
                        Shadow(
                          color: SanctuaryDecor.heroTextShadow,
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                AppText(
                  _description,
                  style: type.bodySmall?.copyWith(
                    color: SanctuaryPalette.onDark,
                  ),
                ),
                const SizedBox(height: 14),
                if (stackActions) ...[
                  SizedBox(width: double.infinity, child: book),
                  const SizedBox(height: 10),
                  SizedBox(width: double.infinity, child: directions),
                ] else
                  Row(
                    children: [
                      Expanded(child: book),
                      const SizedBox(width: 10),
                      directions,
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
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
      borderRadius: BorderRadius.circular(24),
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
                        fontWeight: FontWeight.w600,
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
                        borderRadius: BorderRadius.circular(12),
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
