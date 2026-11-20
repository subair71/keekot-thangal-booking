import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../booking/presentation/visit_notice_dialog.dart';
import 'home_booking_sheet.dart';

class HomeWelcomeHero extends StatelessWidget {
  const HomeWelcomeHero({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final mobile = constraints.maxWidth < 650;
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                mobile
                    ? 'assets/brand/maqam-hero-compact.webp'
                    : 'assets/brand/maqam-hero.webp',
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                excludeFromSemantics: true,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.forest.withValues(alpha: .94),
                      AppColors.forest.withValues(alpha: mobile ? .30 : .06),
                    ],
                    stops: const [0, 1],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: mobile ? 22 : 44,
                vertical: mobile ? 28 : 38,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppText(
                    'CHAVAKKAD, KERALA',
                    style: TextStyle(
                      color: AppColors.mintStrong,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 650),
                    child: AppText(
                      'A peaceful place.\nA heartfelt visit.',
                      style: TextStyle(
                        fontFamily: 'Playfair Display',
                        fontSize: mobile ? 32 : 48,
                        color: AppColors.ivory,
                        height: 1.15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: const AppText(
                      'Plan a reverent visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for spiritual counsel, guidance, and authentic dua at the sanctified family bungalow.',
                      style: TextStyle(
                        color: AppColors.ivory,
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    key: const ValueKey('home-hero-booking'),
                    onPressed: () => MediaQuery.sizeOf(context).width < 768
                        ? showHomeBookingSheet(context)
                        : startVisitorBooking(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.mintStrong,
                      foregroundColor: AppColors.emerald,
                      minimumSize: const Size(160, 50),
                    ),
                    child: const AppText('Book a visit'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
