import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/visitor_design.dart';
import '../../booking/presentation/visit_notice_dialog.dart';
import '../../nikah/application/nikah_launch.dart';
import '../data/visitor_copy.dart';
import 'home_notice_banner.dart';
import 'media/video_catalog.dart';

class MobileSanctuaryHome extends ConsumerWidget {
  const MobileSanctuaryHome({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(configurationProvider);
    final schedule = config.asData?.value;
    final placeholder = config.hasError
        ? tr(context, 'Visiting hours unavailable')
        : '…';
    return ListView(
      key: const PageStorageKey('sanctuary-mobile-scroll'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        const HomeNoticeBanner(),
        Container(
          decoration: VisitorInk.panel(
            gradient: VisitorInk.gradient,
            border: VisitorInk.gold,
            radius: 24,
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  const VisitorPill(
                    'CHAVAKKAD, KERALA',
                    background: Color(0xff414d30),
                    border: Color(0xff7a7349),
                  ),
                  AppText(
                    '100% Free Booking',
                    style: VisitorInk.body(
                      10,
                      const Color(0xffd5e2da),
                      FontWeight.w600,
                    ),
                  ),
                ],
              ),
              AppText(
                VisitorCopy.heroHeading,
                style: VisitorInk.title(24, VisitorInk.lightGold),
              ),
              AppText(
                VisitorCopy.heroSub,
                style: VisitorInk.body(11.5, const Color(0xffe6efe9)),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  for (final info in [
                    (
                      'Visiting hours',
                      schedule?.hoursForDate(VisitClock.today()) ?? placeholder,
                    ),
                    (
                      'Time for your visit',
                      schedule == null
                          ? placeholder
                          : '${schedule.slotDurationMinutes} minutes per slot',
                    ),
                  ])
                    Expanded(
                      child: Container(
                        decoration: VisitorInk.panel(
                          color: VisitorInk.deep,
                          border: const Color(0xff5e5939),
                          radius: 12,
                        ),
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              info.$1,
                              style: VisitorInk.body(
                                10.5,
                                VisitorInk.gold,
                                FontWeight.w700,
                              ),
                            ),
                            AppText(
                              info.$2,
                              style: VisitorInk.body(10.5, VisitorInk.canvas),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              VisitorButton(
                'Book a visit',
                () => startVisitorBooking(context),
                key: const ValueKey('home-booking-open'),
                gold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _NikahFeature(),
        const SizedBox(height: 16),
        Container(
          decoration: VisitorInk.panel(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              const AppText(
                VisitorCopy.simplifiedEyebrow,
                style: VisitorInk.eyebrow,
              ),
              AppText(VisitorCopy.simplifiedTitle, style: VisitorInk.title(18)),
              for (final step in VisitorCopy.steps)
                Container(
                  decoration: VisitorInk.panel(
                    color: const Color(0xfffdfbf8),
                    radius: 12,
                  ),
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      VisitorPill(step.$1),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              step.$2,
                              style: VisitorInk.body(
                                12,
                                VisitorInk.ink,
                                FontWeight.w700,
                              ),
                            ),
                            AppText(
                              step.$3,
                              style: VisitorInk.body(11, VisitorInk.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _VideoHighlights(),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: AppText(
                'Visiting Etiquette',
                style: VisitorInk.body(14, VisitorInk.ink, FontWeight.w700),
              ),
            ),
            Flexible(
              child: TextButton(
                onPressed: () => context.go('/?section=guide'),
                child: const AppText('Full Guide'),
              ),
            ),
          ],
        ),
        const VisitorEtiquette(),
      ],
    );
  }
}

class _NikahFeature extends ConsumerWidget {
  const _NikahFeature();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final launched = ref.watch(nikahLaunchedProvider);
    return Container(
      decoration: VisitorInk.panel(
        border: VisitorInk.gold,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [VisitorInk.card, Color(0xffefe6d2)],
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 8,
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: VisitorInk.green,
                child: NikahRings(color: VisitorInk.gold),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      'Nikah',
                      style: VisitorInk.title(18, VisitorInk.green),
                    ),
                    AppText(
                      VisitorCopy.nikahTagline,
                      style: VisitorInk.body(
                        10,
                        VisitorInk.ochre,
                        FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (!launched) const Flexible(child: VisitorPill('Coming soon')),
            ],
          ),
          AppText(
            launched
                ? 'Explore profiles with privacy and consent.'
                : VisitorCopy.nikahDesc,
            style: VisitorInk.body(11.5),
          ),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              for (final label in VisitorCopy.highlights)
                VisitorPill(
                  '✓ ${tr(context, label)}',
                  background: Colors.white,
                  foreground: VisitorInk.green,
                  border: VisitorInk.line,
                ),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: VisitorButton(
                  'Register Profile',
                  () => context.go('/nikah/register'),
                  key: const ValueKey('nikah-register'),
                ),
              ),
              Expanded(
                child: VisitorButton(
                  'Browse Profiles',
                  () => context.go('/nikah'),
                  key: const ValueKey('nikah-browse'),
                  outlined: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VideoHighlights extends StatelessWidget {
  const _VideoHighlights();
  @override
  Widget build(BuildContext context) {
    void videos() => context.go('/?section=videos');
    return Container(
      decoration: VisitorInk.panel(
        color: VisitorInk.green,
        border: VisitorInk.gold,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            children: [
              Expanded(
                child: AppText(
                  VisitorCopy.videosEyebrow,
                  style: VisitorInk.eyebrow.copyWith(color: VisitorInk.gold),
                ),
              ),
              Flexible(
                child: TextButton(
                  onPressed: videos,
                  child: Text(
                    '${tr(context, "All")} ${maqamVideos.length} →',
                    style: VisitorInk.body(
                      11,
                      VisitorInk.lightGold,
                      FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          AppText(
            VisitorCopy.videosTitle,
            style: VisitorInk.title(18, VisitorInk.canvas),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              for (final video in maqamVideos.where((v) => !v.isShort).take(2))
                Expanded(
                  child: Material(
                    color: VisitorInk.deep,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xff696341)),
                    ),
                    child: InkWell(
                      onTap: videos,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            const Icon(
                              Icons.play_circle_outline,
                              color: VisitorInk.gold,
                              size: 16,
                            ),
                            Text(
                              video.localizedTitle(AppLanguage.of(context)),
                              style: VisitorInk.body(11, VisitorInk.canvas),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class VisitorEtiquette extends ConsumerWidget {
  const VisitorEtiquette({super.key, this.list = false});
  final bool list;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arrival = ref
        .watch(configurationProvider)
        .asData
        ?.value
        .arrivalMinutes;
    final icons = [
      Icons.checkroom_outlined,
      Icons.schedule,
      Icons.volume_off_outlined,
      Icons.qr_code_2,
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final single = list || MediaQuery.textScalerOf(context).scale(12) > 19;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, item) in VisitorCopy.etiquette.indexed)
              Container(
                width: single
                    ? constraints.maxWidth
                    : (constraints.maxWidth - 8) / 2,
                padding: const EdgeInsets.all(12),
                decoration: VisitorInk.panel(),
                child: Flex(
                  direction: list ? Axis.horizontal : Axis.vertical,
                  crossAxisAlignment: list
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: VisitorInk.gold,
                      child: Icon(icons[i], size: 16, color: VisitorInk.green),
                    ),
                    Flexible(
                      flex: list ? 1 : 0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            item.$1,
                            style: VisitorInk.body(
                              12,
                              VisitorInk.ink,
                              FontWeight.w700,
                            ),
                          ),
                          AppText(
                            i == 1
                                ? (arrival == null
                                      ? 'Follow the arrival time on your booking.'
                                      : 'Please arrive $arrival minutes before your visit.')
                                : item.$2,
                            style: VisitorInk.body(11, VisitorInk.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class VisitorGuide extends StatelessWidget {
  const VisitorGuide({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      AppText(VisitorCopy.welcomeTitle, style: VisitorInk.title(24)),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: VisitorInk.panel(),
        child: AppText(VisitorCopy.welcomeBody, style: VisitorInk.body(12)),
      ),
      const VisitorEtiquette(list: true),
      OutlinedButton.icon(
        onPressed: () => context.go('/information'),
        icon: const Icon(Icons.privacy_tip_outlined, size: 16),
        label: const AppText('Visitor Information & Privacy'),
      ),
    ],
  );
}

class RemembranceProgrammes extends StatelessWidget {
  const RemembranceProgrammes({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      AppText(VisitorCopy.remembranceTitle, style: VisitorInk.title(24)),
      for (final item in VisitorCopy.programmes)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: VisitorInk.panel(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              VisitorPill(
                item.$1,
                background: const Color(0xfff5efe0),
                foreground: VisitorInk.ochre,
              ),
              AppText(item.$2, style: VisitorInk.title(18)),
              AppText(item.$3, style: VisitorInk.body(12, VisitorInk.muted)),
            ],
          ),
        ),
    ],
  );
}
