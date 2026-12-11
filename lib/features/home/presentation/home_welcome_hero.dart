import 'package:flutter/material.dart';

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

  Widget _mobileHero(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Material(
      color: SanctuaryPremiumColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: SanctuaryPremiumColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            alignment: Alignment.bottomLeft,
            children: [
              Positioned.fill(
                child: Image.asset(
                  AppBrand.mobileHeroImage,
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
                        Color(0x22133222),
                        Color(0xA6133222),
                        Color(0xF2113529),
                      ],
                      stops: [0, .45, 1],
                    ),
                  ),
                ),
              ),
              Container(
                constraints: const BoxConstraints(minHeight: 210),
                alignment: Alignment.bottomLeft,
                padding: const EdgeInsets.fromLTRB(18, 28, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: SanctuaryPremiumColors.goldWash,
                          size: 14,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: AppText(
                            'Chavakkad, Kerala',
                            style: type.labelMedium?.copyWith(
                              color: SanctuaryPremiumColors.goldWash,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      header: true,
                      child: AppText(
                        _title,
                        style: type.headlineLarge?.copyWith(
                          color: Colors.white,
                          shadows: const [
                            Shadow(color: Color(0x66133222), blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      key: const ValueKey('home-hero-booking'),
                      onPressed: () => showHomeBookingSheet(context),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        backgroundColor: SanctuaryPremiumColors.goldWash,
                        foregroundColor: AppColors.forest,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.calendar_today_outlined, size: 17),
                      label: AppText(
                        'Book a visit',
                        style: type.labelLarge?.copyWith(color: AppColors.forest),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  _description,
                  style: type.bodyMedium?.copyWith(color: HomeColors.muted),
                ),
                const SizedBox(height: 8),
                AppText(
                  'Booking is free',
                  style: type.bodySmall?.copyWith(color: HomeColors.muted),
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
                    Color(0xF2064E3B),
                    Color(0xD9064E3B),
                    Color(0x33064E3B),
                  ],
                ),
              ),
              child: Image.asset(
                AppBrand.heroImage,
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
                        fontFamily: 'Playfair Display',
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
