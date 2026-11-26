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
    final english = AppLanguage.of(context) == 'en';
    final heading = mobile
        ? Theme.of(context).textTheme.displayMedium!.copyWith(
            fontSize: english ? 36 : 34,
            letterSpacing: english ? -.3 : 0,
            height: english ? 1.1 : 1.6,
            color: Colors.white,
          )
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
                  ? 'assets/brand/maqam-hero-compact.webp'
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
            constraints: BoxConstraints(minHeight: mobile ? 384 : 320),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?header,
                Padding(
                  padding: mobile
                      ? const EdgeInsets.fromLTRB(16, 24, 16, 0)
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
                            _HeroBadge(
                              'CHAVAKKAD, KERALA',
                              mobileEnglish: mobile && english,
                            ),
                            if (mobile)
                              _HeroBadge(
                                '100% Free Booking',
                                mobileEnglish: english,
                                outlined: true,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Semantics(
                        header: true,
                        child: AppText(
                          'A peaceful place.\nA heartfelt visit.',
                          style: heading,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: AppText(
                          'Plan a reverent visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for spiritual counsel, guidance, and authentic dua at the sanctified family bungalow.',
                          style: TextStyle(
                            color: HomeColors.ivory,
                            fontSize: mobile ? (english ? 15.4 : 14) : 15,
                            letterSpacing: mobile && english ? .3 : null,
                            height: mobile && !english ? 1.6 : 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: mobile ? double.infinity : null,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              mobile ? 20 : 12,
                            ),
                            boxShadow: mobile
                                ? const [
                                    BoxShadow(
                                      color: Color(0x4400231B),
                                      blurRadius: 16,
                                      offset: Offset(0, 8),
                                    ),
                                  ]
                                : null,
                          ),
                          child: FilledButton.icon(
                            key: const ValueKey('home-hero-booking'),
                            onPressed: () => mobile
                                ? showHomeBookingSheet(context)
                                : startVisitorBooking(context),
                            style: FilledButton.styleFrom(
                              minimumSize: Size(160, mobile ? 54 : 44),
                              backgroundColor: mobile
                                  ? const Color(0xFFFFF6E7)
                                  : HomeColors.sand,
                              foregroundColor: HomeColors.primary,
                              elevation: 0,
                              side: mobile
                                  ? const BorderSide(color: Colors.white70)
                                  : null,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  mobile ? 20 : 12,
                                ),
                              ),
                            ),
                            iconAlignment: IconAlignment.end,
                            icon: const Icon(Icons.arrow_forward, size: 18),
                            label: AppText(
                              'Book a visit',
                              style: mobile
                                  ? TextStyle(
                                      fontSize: english ? 16 : 15,
                                      fontWeight: FontWeight.w600,
                                    )
                                  : const TextStyle(fontSize: 15),
                            ),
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
  const _HeroBadge(
    this.label, {
    required this.mobileEnglish,
    this.outlined = false,
  });
  final String label;
  final bool outlined, mobileEnglish;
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: AppText(
        label,
        style: TextStyle(
          fontSize: mobileEnglish ? 12.65 : 11.5,
          height: 1.25,
          color: HomeColors.sand,
          letterSpacing: .5,
        ),
      ),
    ),
  );
}
