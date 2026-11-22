import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../booking/presentation/visit_notice_dialog.dart';
import 'home_booking_sheet.dart';

class HomeWelcomeHero extends StatelessWidget {
  const HomeWelcomeHero({super.key, this.header});
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final mobile = header != null;
    final radius = mobile
        ? const BorderRadius.vertical(bottom: Radius.circular(24))
        : BorderRadius.circular(24);
    return Material(
      elevation: 3,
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
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: mobile ? Alignment.topCenter : Alignment.centerLeft,
                  end: mobile ? Alignment.bottomCenter : Alignment.centerRight,
                  colors: mobile
                      ? const [
                          Color(0xD9064E3B),
                          Color(0x59064E3B),
                          Color(0xF2064E3B),
                        ]
                      : const [
                          Color(0xF2064E3B),
                          Color(0xD9064E3B),
                          Color(0x33064E3B),
                        ],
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
                      ? const EdgeInsets.fromLTRB(16, 16, 16, 24)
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
                            const _HeroBadge('CHAVAKKAD, KERALA'),
                            if (mobile)
                              const _HeroBadge(
                                '100% Free Booking',
                                outlined: true,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Semantics(
                        header: true,
                        child: AppText(
                          'A peaceful place.\nA heartfelt visit.',
                          style: TextStyle(
                            fontFamily: 'Playfair Display',
                            fontSize: mobile ? 32 : 48,
                            height: 38 / 32,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: AppText(
                          'Plan a reverent visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for spiritual counsel, guidance, and authentic dua at the sanctified family bungalow.',
                          style: TextStyle(
                            color: HomeColors.ivory,
                            fontSize: mobile ? 13 : 15,
                            height: 20 / 13,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: mobile ? double.infinity : null,
                        child: FilledButton.icon(
                          key: const ValueKey('home-hero-booking'),
                          onPressed: () => mobile
                              ? showHomeBookingSheet(context)
                              : startVisitorBooking(context),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(160, 44),
                            backgroundColor: HomeColors.sand,
                            foregroundColor: HomeColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          iconAlignment: IconAlignment.end,
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          label: const AppText('Book a visit'),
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
  const _HeroBadge(this.label, {this.outlined = false});
  final String label;
  final bool outlined;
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: AppText(
        label,
        style: const TextStyle(
          fontSize: 11,
          height: 1.25,
          color: HomeColors.sand,
          letterSpacing: .5,
        ),
      ),
    ),
  );
}
