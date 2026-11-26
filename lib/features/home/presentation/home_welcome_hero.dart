import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../booking/presentation/visit_notice_dialog.dart';
import 'home_booking_sheet.dart';
import 'home_hero_foliage.dart';

class HomeWelcomeHero extends StatelessWidget {
  const HomeWelcomeHero({super.key, this.header});
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final mobile = header != null;
    final type = Theme.of(context).textTheme;
    final heading = mobile
        ? type.headlineLarge!.copyWith(color: Colors.white)
        : const TextStyle(
            fontFamily: 'Playfair Display',
            fontSize: 48,
            height: 1.16,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          );
    final radius = mobile ? BorderRadius.zero : BorderRadius.circular(24);
    return Material(
      elevation: mobile ? 0 : 3,
      shadowColor: HomeColors.primary.withValues(alpha: .25),
      color: HomeColors.emerald,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              mobile
                  ? AppBrand.mobileHeroImage
                  : 'assets/brand/maqam-hero.webp',
              fit: BoxFit.cover,
              alignment: mobile ? Alignment.center : Alignment.centerRight,
              excludeFromSemantics: true,
            ),
          ),
          if (mobile && !MediaQuery.disableAnimationsOf(context))
            const Positioned.fill(child: HomeHeroFoliage()),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: mobile ? Alignment.topCenter : Alignment.centerLeft,
                  end: mobile ? Alignment.bottomCenter : Alignment.centerRight,
                  colors: mobile
                      ? const [
                          Color(0xC8003427),
                          Color(0x71064E3B),
                          Color(0xA007543B),
                          Color(0xFF0A5B3F),
                        ]
                      : const [
                          Color(0xF2064E3B),
                          Color(0xD9064E3B),
                          Color(0x33064E3B),
                        ],
                  stops: mobile ? const [0, .35, .72, 1] : null,
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: mobile ? 0 : 320),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?header,
                Padding(
                  padding: mobile
                      ? const EdgeInsets.fromLTRB(20, 12, 20, 12)
                      : const EdgeInsets.symmetric(
                          horizontal: 44,
                          vertical: 38,
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            _HeroBadge('CHAVAKKAD, KERALA', mobile: mobile),
                            if (mobile)
                              _HeroBadge(
                                '100% Free Booking',
                                mobile: true,
                                outlined: true,
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: mobile ? 10 : 14),
                      Semantics(
                        header: true,
                        child: AppText(
                          'A peaceful place.\nA heartfelt visit.',
                          style: heading,
                        ),
                      ),
                      SizedBox(height: mobile ? 8 : 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: AppText(
                          'Plan a reverent visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for spiritual counsel, guidance, and authentic dua at the sanctified family bungalow.',
                          style: mobile
                              ? type.bodySmall?.copyWith(
                                  color: HomeColors.ivory,
                                )
                              : const TextStyle(
                                  color: HomeColors.ivory,
                                  fontSize: 15,
                                  height: 1.5,
                                ),
                        ),
                      ),
                      SizedBox(height: mobile ? 12 : 18),
                      SizedBox(
                        width: mobile ? double.infinity : null,
                        child: FilledButton.icon(
                          key: const ValueKey('home-hero-booking'),
                          onPressed: () => mobile
                              ? showHomeBookingSheet(context)
                              : startVisitorBooking(context),
                          style: FilledButton.styleFrom(
                            minimumSize: mobile ? null : const Size(160, 44),
                            backgroundColor: mobile
                                ? const Color(0xFFFFF6E7)
                                : HomeColors.sand,
                            foregroundColor: HomeColors.primary,
                            elevation: 0,
                            shape: mobile
                                ? null
                                : RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                          ),
                          iconAlignment: IconAlignment.end,
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          label: AppText(
                            'Book a visit',
                            style: mobile
                                ? null
                                : const TextStyle(fontSize: 15),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge(this.label, {required this.mobile, this.outlined = false});
  final String label;
  final bool outlined, mobile;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: HomeColors.emerald.withValues(alpha: .85),
      borderRadius: BorderRadius.circular(30),
      border: outlined
          ? Border.all(color: HomeColors.sand.withValues(alpha: .5))
          : null,
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(
        horizontal: mobile ? 8 : 12,
        vertical: mobile ? 3 : 5,
      ),
      child: AppText(
        label,
        style: mobile
            ? Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: HomeColors.sand)
            : const TextStyle(
                fontSize: 11.5,
                height: 1.25,
                color: HomeColors.sand,
                letterSpacing: .5,
              ),
      ),
    ),
  );
}
