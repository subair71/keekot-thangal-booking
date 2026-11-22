import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/booking_share_button.dart';
import '../../booking/presentation/visit_notice_dialog.dart';
import 'home_booking_sheet.dart';

class HomeWelcomeHero extends ConsumerWidget {
  const HomeWelcomeHero({super.key, this.mobile = false});
  final bool mobile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration = mobile
        ? ref.watch(configurationProvider).asData?.value.slotDurationMinutes
        : null;
    final book = FilledButton.icon(
      key: const ValueKey('home-hero-booking'),
      onPressed: () =>
          mobile ? showHomeBookingSheet(context) : startVisitorBooking(context),
      style: FilledButton.styleFrom(
        foregroundColor: mobile ? MaqamColors.deep : HomeColors.primary,
        backgroundColor: mobile ? MaqamColors.gold : HomeColors.sand,
        minimumSize: Size(mobile ? 130 : 160, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mobile ? 24 : 12),
        ),
      ),
      iconAlignment: IconAlignment.end,
      icon: const Icon(Icons.arrow_forward, size: 18),
      label: const AppText('Book a visit', style: TextStyle(fontSize: 15)),
    );
    return Material(
      elevation: mobile ? 0 : 3,
      color: MaqamColors.forest,
      shadowColor: HomeColors.primary.withValues(alpha: .25),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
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
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: mobile
                      ? const [
                          Color(0xF0143D2B),
                          Color(0xDA143D2B),
                          Color(0xAA0B2218),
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
          Container(
            constraints: BoxConstraints(minHeight: mobile ? 200 : 320),
            padding: EdgeInsets.symmetric(
              horizontal: mobile ? 20 : 44,
              vertical: mobile ? 18 : 38,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (mobile)
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      const AppText(
                        '100% Free Booking',
                        style: TextStyle(
                          fontSize: 12,
                          color: MaqamColors.warm,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (duration != null)
                        AppText(
                          '$duration minutes per slot',
                          style: const TextStyle(
                            fontSize: 12,
                            color: MaqamColors.warm,
                          ),
                        ),
                    ],
                  )
                else
                  const _HeroBadge('CHAVAKKAD, KERALA'),
                SizedBox(height: mobile ? 8 : 14),
                Semantics(
                  header: true,
                  child: AppText(
                    'A peaceful place.\nA heartfelt visit.',
                    style: TextStyle(
                      fontFamily: mobile
                          ? 'Plus Jakarta Sans'
                          : 'Playfair Display',
                      fontSize: mobile ? 27 : 48,
                      height: 1.16,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(height: mobile ? 7 : 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: AppText(
                    'Plan a reverent visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for spiritual counsel, guidance, and authentic dua at the sanctified family bungalow.',
                    style: TextStyle(
                      color: HomeColors.ivory,
                      fontSize: mobile ? 12 : 15,
                      height: 1.45,
                    ),
                  ),
                ),
                SizedBox(height: mobile ? 10 : 18),
                if (mobile)
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      book,
                      BookingShareButton(
                        builder: (share) => IconButton(
                          onPressed: share,
                          tooltip: tr(context, 'Share booking link'),
                          style: IconButton.styleFrom(
                            foregroundColor: MaqamColors.ivory,
                            side: const BorderSide(color: Colors.white38),
                          ),
                          icon: const Icon(Icons.share_outlined, size: 18),
                        ),
                      ),
                    ],
                  )
                else
                  book,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: HomeColors.emerald.withValues(alpha: .85),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: AppText(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          height: 1.25,
          color: HomeColors.sand,
          letterSpacing: .5,
        ),
      ),
    ),
  );
}
