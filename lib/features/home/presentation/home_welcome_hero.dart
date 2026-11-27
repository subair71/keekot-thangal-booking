import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../booking/presentation/visit_notice_dialog.dart';
import 'home_booking_sheet.dart';

class HomeWelcomeHero extends StatelessWidget {
  const HomeWelcomeHero({super.key, this.mobile = false});
  final bool mobile;

  @override
  Widget build(BuildContext context) {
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
    // Keep the building visible above the copy, including at large text sizes.
    final photoHeight = (MediaQuery.sizeOf(context).width * .56).clamp(
      180.0,
      260.0,
    );
    return Material(
      elevation: mobile ? 0 : 3,
      shadowColor: HomeColors.primary.withValues(alpha: .25),
      color: HomeColors.emerald,
      borderRadius: BorderRadius.circular(mobile ? 18 : 24),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: mobile ? photoHeight : null,
            bottom: mobile ? null : 0,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                gradient: mobile
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Color(0x10064E3B),
                          Color(0xBB064735),
                          HomeColors.emerald,
                        ],
                        stops: [0, .38, .70, 1],
                      )
                    : const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Color(0xF2064E3B),
                          Color(0xD9064E3B),
                          Color(0x33064E3B),
                        ],
                      ),
              ),
              child: Image.asset(
                mobile ? AppBrand.mobileHeroImage : AppBrand.heroImage,
                fit: BoxFit.cover,
                alignment: mobile ? Alignment.center : Alignment.centerRight,
                excludeFromSemantics: true,
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: mobile ? 0 : 320),
            child: Padding(
              padding: mobile
                  ? EdgeInsets.fromLTRB(18, photoHeight * .69, 18, 14)
                  : const EdgeInsets.symmetric(horizontal: 44, vertical: 38),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (mobile)
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: AppText(
                            'Chavakkad, Kerala',
                            style: type.labelMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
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
                  SizedBox(height: mobile ? 8 : 14),
                  Semantics(
                    header: true,
                    child: AppText(
                      'A peaceful place.\nA heartfelt visit.',
                      style: heading,
                    ),
                  ),
                  SizedBox(height: mobile ? 6 : 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: AppText(
                      mobile
                          ? 'Visit for spiritual counsel, guidance and dua.'
                          : 'Plan a reverent visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for spiritual counsel, guidance, and authentic dua at the sanctified family bungalow.',
                      style: mobile
                          ? type.bodyMedium?.copyWith(color: HomeColors.ivory)
                          : const TextStyle(
                              color: HomeColors.ivory,
                              fontSize: 15,
                              height: 1.5,
                            ),
                    ),
                  ),
                  SizedBox(height: mobile ? 14 : 18),
                  SizedBox(
                    width: mobile ? double.infinity : null,
                    child: FilledButton.icon(
                      key: const ValueKey('home-hero-booking'),
                      onPressed: () => mobile
                          ? showHomeBookingSheet(context)
                          : startVisitorBooking(context),
                      style: FilledButton.styleFrom(
                        minimumSize: mobile
                            ? const Size(0, 48)
                            : const Size(160, 44),
                        backgroundColor: mobile
                            ? const Color(0xFFFFF6E7)
                            : HomeColors.sand,
                        foregroundColor: HomeColors.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: AppText(
                        'Book a visit',
                        style: mobile
                            ? type.titleLarge?.copyWith(
                                color: HomeColors.primary,
                              )
                            : const TextStyle(fontSize: 15),
                      ),
                    ),
                  ),
                  if (mobile) ...[
                    const SizedBox(height: 6),
                    Center(
                      child: AppText(
                        'Booking is free',
                        style: type.bodySmall?.copyWith(
                          color: HomeColors.ivory,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
