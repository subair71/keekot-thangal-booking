import 'home_welcome_hero.dart';
import '../../../core/widgets/sanctuary_navigation_drawer.dart';
import '../../booking/presentation/visit_notice_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../data/sanctuary_content.dart';
import 'home_notice_banner.dart';
import 'media/sanctuary_video_archive.dart';

const _small = TextStyle(fontSize: 12, height: 1.55);
const _body = TextStyle(fontSize: 14, height: 1.6);

class MobileSanctuaryHome extends StatefulWidget {
  const MobileSanctuaryHome({super.key, this.section});
  final String? section;

  @override
  State<MobileSanctuaryHome> createState() => _MobileSanctuaryHomeState();
}

class _MobileSanctuaryHomeState extends State<MobileSanctuaryHome> {
  @override
  void initState() {
    super.initState();
    handleBookingLink();
  }

  @override
  void didUpdateWidget(covariant MobileSanctuaryHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.section != oldWidget.section) handleBookingLink();
  }

  void handleBookingLink() {
    if (widget.section != 'book') return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.section == 'book') startVisitorBooking(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final details = switch (widget.section) {
      'guide' => const [_Etiquette(), _VisitSteps(), _Location()],
      'heritage' => const [HomeWelcomeHero()],
      'videos' => const [SanctuaryVideoArchive()],
      'remembrance' => const [_Programmes()],
      'questions' => const [_Questions()],
      _ => null,
    };
    return SingleChildScrollView(
      key: PageStorageKey('mobile-home-${widget.section ?? 'home'}'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (details != null)
            for (final detail in details)
              Padding(padding: const EdgeInsets.only(bottom: 16), child: detail)
          else ...[
            Semantics(
              header: true,
              child: AppText(
                'Assalamu Alaikum',
                style: VisitColors.heading.copyWith(fontSize: 28),
              ),
            ),
            const SizedBox(height: 16),
            const _PlanVisitCard(),
            const SizedBox(height: 12),
            _VisitLink(
              title: 'Important Visit Notice',
              subtitle:
                  'Already booked by phone? Choose your arrival time to get your visit pass.',
              icon: const Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFF8C571B),
                size: 28,
              ),
              color: VisitColors.notice,
              onTap: () => startVisitorBooking(context),
            ),
            const SizedBox(height: 12),
            const HomeNoticeBanner(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _VisitLink(
                    title: 'My Bookings',
                    icon: const Icon(Icons.calendar_month_outlined),
                    onTap: () => context.go('/my-bookings'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _VisitLink(
                    title: 'Visitor Guide',
                    icon: const Icon(Icons.volunteer_activism_outlined),
                    onTap: () => context.go('/?section=guide'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _VisitLink(
              key: const ValueKey('home-nikah'),
              title: 'Nikah',
              subtitle: 'Marriage registration',
              icon: const CircleAvatar(
                backgroundColor: AppColors.mint,
                foregroundColor: AppColors.secondary,
                child: WeddingRingIcon(),
              ),
              onTap: () => context.go('/nikah'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlanVisitCard extends StatelessWidget {
  const _PlanVisitCard();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.forest, AppColors.emerald],
      ),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Stack(
      children: [
        const Positioned.fill(
          child: Align(
            alignment: Alignment.bottomRight,
            child: FractionallySizedBox(
              widthFactor: .28,
              heightFactor: .9,
              child: CustomPaint(
                painter: _ArchPattern(),
                child: SizedBox.expand(),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: FractionallySizedBox(
            widthFactor: .78,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  'Plan Visit',
                  style: TextStyle(color: AppColors.mintStrong),
                ),
                const SizedBox(height: 4),
                const AppText(
                  'Sayyid Ali Noufal Thangal',
                  style: TextStyle(
                    color: AppColors.ivory,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const ValueKey('home-booking-open'),
                  onPressed: () => startVisitorBooking(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.mintStrong,
                    foregroundColor: VisitColors.primary,
                  ),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward),
                  label: const AppText('Book Visit'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Nested pointed arches echo the architectural detail on the visit card.
class _ArchPattern extends CustomPainter {
  const _ArchPattern();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = AppColors.brass
      ..strokeWidth = 1.3;
    for (final scale in [1.0, .76, .52, .3]) {
      final w = size.width * scale;
      final h = size.height * scale;
      final x = size.width * .5;
      final y = size.height;
      canvas.drawPath(
        Path()
          ..moveTo(x - w / 2, y)
          ..lineTo(x - w / 2, y - .5 * h)
          ..cubicTo(x - w / 2, y - .78 * h, x - .1 * w, y - .86 * h, x, y - h)
          ..cubicTo(
            x + .1 * w,
            y - .86 * h,
            x + w / 2,
            y - .78 * h,
            x + w / 2,
            y - .5 * h,
          )
          ..lineTo(x + w / 2, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ArchPattern oldDelegate) => false;
}

class _VisitLink extends StatelessWidget {
  const _VisitLink({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.color = AppColors.cream,
  });
  final String title;
  final String? subtitle;
  final Widget icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = AppText(
      title,
      textAlign: subtitle == null ? TextAlign.center : null,
      style: const TextStyle(
        color: VisitColors.ink,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    );
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: color == VisitColors.notice
              ? const Color(0xFFE3CB87)
              : VisitColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: IconTheme(
            data: const IconThemeData(color: VisitColors.primary, size: 26),
            child: subtitle == null
                ? Column(children: [icon, const SizedBox(height: 6), label])
                : Row(
                    children: [
                      icon,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            label,
                            const SizedBox(height: 2),
                            AppText(
                              subtitle!,
                              style: const TextStyle(
                                color: VisitColors.ink,
                                fontSize: 13,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 20),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class SanctuaryHeading extends StatelessWidget {
  const SanctuaryHeading(
    this.eyebrow,
    this.title,
    this.subtitle, {
    super.key,
    this.dark = false,
    this.center = false,
    this.showSubtitleInEnglish = false,
  });
  final String eyebrow, title, subtitle;
  final bool dark, center, showSubtitleInEnglish;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    children: [
      AppText(
        eyebrow,
        textAlign: center ? TextAlign.center : null,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
          color: dark ? AppColors.mintStrong : AppColors.secondary,
        ),
      ),
      const SizedBox(height: 4),
      Semantics(
        header: true,
        child: AppText(
          title,
          textAlign: center ? TextAlign.center : null,
          style: TextStyle(
            fontFamily: 'Playfair Display',
            fontSize: 26,
            height: 1.3,
            color: dark ? AppColors.ivory : AppColors.primary,
          ),
        ),
      ),
      if (subtitle.isNotEmpty &&
          (showSubtitleInEnglish || AppLanguage.of(context) == 'ml'))
        AppText(
          subtitle,
          textAlign: center ? TextAlign.center : null,
          style: TextStyle(
            fontFamily: AppLanguage.of(context) == 'ml'
                ? 'Noto Sans Malayalam'
                : 'Plus Jakarta Sans',
            fontSize: 12,
            height: 1.65,
            color: dark ? AppColors.mintStrong : AppColors.muted,
          ),
        ),
    ],
  );
}

class _VisitSteps extends ConsumerWidget {
  const _VisitSteps();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SanctuaryHeading(
          'SEAMLESS PILGRIM PATH',
          '3 Simple Steps to Visit',
          'സന്ദർശനം 3 ലളിതമായ ഘട്ടങ്ങളിൽ',
          center: true,
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SurfaceCard(
              color: AppColors.cream,
              padding: 14,
              borderColor: Colors.transparent,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: AppColors.emerald,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        color: AppColors.mintStrong,
                        fontFamily: 'Playfair Display',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          steps[i].$1,
                          style: _body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        AppText(steps[i].$2, style: _small),
                        const SizedBox(height: 4),
                        if (AppLanguage.of(context) == 'ml')
                          AppText(
                            steps[i].$3,
                            style: _small.copyWith(
                              fontFamily: 'Noto Sans Malayalam',
                              fontSize: 10,
                              color: AppColors.secondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Programmes extends ConsumerWidget {
  const _Programmes();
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

class _Etiquette extends StatelessWidget {
  const _Etiquette();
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

class _Questions extends ConsumerStatefulWidget {
  const _Questions();
  @override
  ConsumerState<_Questions> createState() => _QuestionsState();
}

class _QuestionsState extends ConsumerState<_Questions> {
  int? expanded;
  @override
  Widget build(BuildContext context) {
    final minutes = ref
        .watch(configurationProvider)
        .asData
        ?.value
        .slotDurationMinutes;
    final questions = [
      (
        minutes == null
            ? 'Why are visits scheduled in time slots?'
            : 'Why are visits scheduled in $minutes-minute slots?',
        'The allocated window ensures each family receives unhurried, private time for personal dua and spiritual advice without overcrowded waiting halls. It honors every visitor’s time and devotion.',
      ),
      (
        'Are there any fees or donations required for booking?',
        'Absolutely not. Booking is completely free. The digital pass helps manage visitor numbers and arrange visits in an orderly way.',
      ),
      (
        'Can I bring elderly family members or wheelchairs?',
        'Yes. Ground-floor access is prioritized. The Khadim volunteers are stationed at the main entrance to assist wheelchair access directly into the counseling veranda.',
      ),
      (
        'What if I need to cancel or change my reserved time?',
        'Open your digital pass using your verified phone number. Cancel an eligible booking from My Bookings, then choose a new slot. Releasing an unwanted slot allows waiting families to visit.',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SanctuaryHeading(
          'CLEAR GUIDANCE',
          'Frequently Asked Questions',
          'പതിവായി ചോദിക്കുന്ന ചോദ്യങ്ങൾ',
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < questions.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Semantics(
                    expanded: expanded == i,
                    child: InkWell(
                      onTap: () =>
                          setState(() => expanded = expanded == i ? null : i),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: AppText(
                                questions[i].$1,
                                style: _small.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            AnimatedRotation(
                              turns: expanded == i ? .5 : 0,
                              duration: const Duration(milliseconds: 180),
                              child: const Icon(
                                Icons.expand_more,
                                size: 20,
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    child: expanded == i
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                            child: AppText(questions[i].$2, style: _body),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Location extends ConsumerWidget {
  const _Location();
  Future<void> open(BuildContext context, Uri uri) async {
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
          context.mounted) {
        showMessage(context, 'Unable to open this link. Please try again.');
      }
    } catch (_) {
      if (context.mounted) {
        showMessage(context, 'Unable to open this link. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(configurationProvider).asData?.value;
    final content = ref.watch(sanctuaryContentProvider);
    final configured = Uri.tryParse(config?.locationUrl ?? '');
    final location =
        configured != null && ['https', 'http'].contains(configured.scheme)
        ? configured
        : Uri.parse('https://maps.app.goo.gl/EeBuXUcd7LHgeig17?g_st=ic');
    return SurfaceCard(
      color: AppColors.cream,
      padding: 16,
      borderColor: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SanctuaryHeading('SANCTUARY LOCATION', 'Keekkott Bungalow', ''),
          const AppText(
            'Chavakkad, Thrissur District, Kerala 680506, India.',
            style: _small,
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 176,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/brand/stitch/map.jpg',
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 8,
                    child: FilledButton.tonalIcon(
                      onPressed: () => open(context, location),
                      icon: const Icon(Icons.near_me_outlined, size: 16),
                      label: const AppText(
                        'Open in Google Maps',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextButton(
            onPressed: () =>
                open(context, Uri(scheme: 'mailto', path: content.email)),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
            ),
            child: Row(
              children: [
                const Icon(Icons.mail_outline, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(content.email, style: _small)),
              ],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.support_agent,
                size: 18,
                color: AppColors.secondary,
              ),
              const SizedBox(width: 8),
              Expanded(child: AppText(content.assistanceHours, style: _small)),
            ],
          ),
          TextButton(
            onPressed: () => context.go('/contact'),
            child: const AppText('Contact us'),
          ),
        ],
      ),
    );
  }
}
