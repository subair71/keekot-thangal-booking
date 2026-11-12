import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/components.dart';
import '../../../core/utils/visit_clock.dart';
import 'quick_booking_card.dart';
import 'home_notice_banner.dart';
import 'home_booking_sheet.dart';
import '../../visitor_information/presentation/information_page.dart';
import 'media/video_gallery.dart';
import 'home_footer.dart';
import 'programme_carousel.dart';
import 'media/youtube_player.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key, this.section});
  final String? section;
  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final videosKey = GlobalKey(),
      remembranceKey = GlobalKey(),
      guideKey = GlobalKey(),
      questionsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _revealSection();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.section != oldWidget.section) _revealSection();
  }

  void _revealSection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.section == 'book' && SanctuaryLayout.mobile(context)) {
        showHomeBookingSheet(context);
        return;
      }
      final key = switch (widget.section) {
        'guide' => guideKey,
        'remembrance' => remembranceKey,
        'videos' => videosKey,
        'questions' => questionsKey,
        _ => null,
      };
      if (key != null) reveal(key);
    });
  }

  void reveal(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration:
          MediaQuery.disableAnimationsOf(context) ||
              MediaQuery.accessibleNavigationOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 350),
      alignment: 0.05,
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(configurationProvider);
    final compact = SanctuaryLayout.mobile(context);
    Widget section(Widget child, {double vertical = 24}) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1320),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 20 : 48,
            vertical: vertical,
          ),
          child: child,
        ),
      ),
    );
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const HomeNoticeBanner(),
          const _MaqamHero(),
          if (compact)
            section(const HomeBookingLauncher())
          else
            section(
              AsyncPanel(
                value: config,
                onRetry: () => ref.invalidate(configurationProvider),
                builder: (c) => QuickBookingCard(config: c),
              ),
            ),
          section(
            AsyncPanel(
              value: config,
              onRetry: () => ref.invalidate(configurationProvider),
              builder: (c) => SurfaceCard(
                color: AppColors.mint,
                padding: 18,
                child: _FeatureGrid(
                  children: [
                    InfoLine(
                      Icons.schedule_outlined,
                      'Visiting hours',
                      c.hoursForDate(VisitClock.today()),
                    ),
                    const InfoLine(
                      Icons.location_on_outlined,
                      'Find us',
                      'Chavakkad, Kerala',
                    ),
                    const InfoLine(
                      Icons.confirmation_number_outlined,
                      'Easy entry',
                      'Your booking. Your digital pass.',
                    ),
                  ],
                ),
              ),
            ),
            vertical: 0,
          ),
          section(
            const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SectionTitle(
                  'YOUR VISIT, SIMPLIFIED',
                  'Arrive prepared. Be fully present.',
                ),
                SizedBox(height: 20),
                _FeatureGrid(
                  children: [
                    _VisitStep(
                      '01',
                      'Choose your time',
                      'Select an available date and time that works for you.',
                    ),
                    _VisitStep(
                      '02',
                      'Confirm your details',
                      'Verify your mobile number and add your visitor details.',
                    ),
                    _VisitStep(
                      '03',
                      'Keep your pass ready',
                      'Show your QR pass and token details on arrival.',
                    ),
                  ],
                ),
              ],
            ),
          ),
          section(
            KeyedSubtree(key: remembranceKey, child: const ProgrammeCarousel()),
          ),
          section(const _HomeFeaturedVideo()),
          section(
            TwoColumn(
              main: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionTitle(
                    'WELCOME TO THE MAQAM',
                    'A place for remembrance. A moment for yourself.',
                  ),
                  const SizedBox(height: 16),
                  const AppText(
                    'Assalamu alaikum. Welcome to Keekkott Sayyid Attakoya Thangal Maqam in Chavakkad, Kerala. Make time for ziyarat, dua and quiet reflection, and approach your visit with a spirit of respect and consideration.',
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/contact'),
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: const AppText('Contact us'),
                  ),
                ],
              ),
              aside: const LocationCard(),
            ),
          ),
          ColoredBox(
            color: AppColors.forest,
            child: section(
              KeyedSubtree(key: videosKey, child: const VideoGallery()),
            ),
          ),
          section(KeyedSubtree(key: guideKey, child: const GuidelinesCard())),
          section(
            TwoColumn(
              main: const _SectionTitle(
                'BEFORE YOU SET OUT',
                'Questions before your visit',
              ),
              aside: KeyedSubtree(
                key: questionsKey,
                child: const _VisitQuestions(),
              ),
            ),
          ),
          HomeFooter(onVideos: () => reveal(videosKey)),
        ],
      ),
    );
  }
}

class _MaqamHero extends StatelessWidget {
  const _MaqamHero();
  @override
  Widget build(BuildContext context) {
    final mobile = SanctuaryLayout.mobile(context);
    final copy = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: mobile ? 24 : 60,
        vertical: mobile ? 22 : 44,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!mobile)
            const AppText(
              AppBrand.name,
              style: TextStyle(
                color: AppColors.mintStrong,
                fontSize: 10,
                letterSpacing: 1,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (!mobile) const SizedBox(height: 16),
          AppText(
            'A peaceful place.\nA heartfelt visit.',
            style: TextStyle(
              fontFamily: 'Playfair Display',
              fontSize: mobile ? 34 : 56,
              height: 1.12,
              color: AppColors.ivory,
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: const AppText(
              'Plan for a visit with Mr. Sayyid Ali Noufal Thangal Al-Aidrose Keekkott for your spiritual advice and dua.',
              style: TextStyle(
                fontSize: 16,
                height: 1.6,
                color: AppColors.ivory,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: () => context.go('/book'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.mintStrong,
                  foregroundColor: AppColors.forest,
                ),
                icon: const Icon(Icons.calendar_month_outlined),
                label: const AppText('Book a visit'),
              ),
              OutlinedButton(
                onPressed: () => context.go('/information'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ivory,
                  side: const BorderSide(color: AppColors.ivory),
                ),
                child: const AppText('Visitor guide'),
              ),
            ],
          ),
        ],
      ),
    );
    return Container(
      color: AppColors.forest,
      child: mobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.asset(
                  'assets/brand/maqam-hero.png',
                  height: 210,
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                  excludeFromSemantics: true,
                ),
                copy,
              ],
            )
          : Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/brand/maqam-hero.png',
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
                          AppColors.forest,
                          AppColors.forest.withValues(alpha: .82),
                          AppColors.forest.withValues(alpha: .05),
                        ],
                        stops: const [0, .36, .82],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1440),
                    child: Align(alignment: Alignment.centerLeft, child: copy),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.eyebrow, this.title);
  final String eyebrow, title;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 30,
        height: 2,
        margin: const EdgeInsets.only(bottom: 14),
        color: AppColors.goldText,
      ),
      AppText(
        eyebrow,
        style: const TextStyle(
          color: AppColors.goldText,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
        ),
      ),
      const SizedBox(height: 14),
      Semantics(
        header: true,
        child: AppText(title, style: Theme.of(context).textTheme.headlineLarge),
      ),
    ],
  );
}

class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth < 550
          ? 1
          : constraints.maxWidth < 900
          ? 2
          : children.length;
      return Wrap(
        spacing: 18,
        runSpacing: 18,
        children: [
          for (final child in children)
            SizedBox(
              width: (constraints.maxWidth - (columns - 1) * 18) / columns,
              child: child,
            ),
        ],
      );
    },
  );
}

class _VisitStep extends StatelessWidget {
  const _VisitStep(this.number, this.title, this.description);
  final String number, title, description;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.outline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.emerald,
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          child: AppText(
            number,
            style: const TextStyle(
              fontFamily: 'Playfair Display',
              fontSize: 22,
              fontWeight: FontWeight.w500,
              color: AppColors.mintStrong,
            ),
          ),
        ),
        const SizedBox(height: 20),
        AppText(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        AppText(description),
      ],
    ),
  );
}

class _VisitQuestions extends ConsumerStatefulWidget {
  const _VisitQuestions();
  @override
  ConsumerState<_VisitQuestions> createState() => _VisitQuestionsState();
}

class _VisitQuestionsState extends ConsumerState<_VisitQuestions> {
  String? openQuestion;
  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          'Questions before you visit',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        for (final item in [
          (
            ref.watch(configurationProvider).asData?.value == null
                ? 'Why are visits scheduled in time slots?'
                : 'Why are visits scheduled in ${ref.watch(configurationProvider).asData!.value.slotDurationMinutes}-minute slots?',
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
          (
            'How do I reserve a visit?',
            'Choose Book a visit, select an available date and time, and follow the steps to verify your mobile number and confirm your visitor details.',
          ),
          (
            'Where can I find my entry pass?',
            'Sign in with the mobile number used for your reservation and open My Bookings. Your confirmed booking contains your QR pass and token details.',
          ),
          (
            'What if my plans change?',
            'Open My Bookings to check whether your booking is eligible for cancellation. If it is, cancel it there before making another reservation.',
          ),
          (
            'Which times are available?',
            'The booking calendar shows the latest available slots and closures. Times are shown in India Standard Time. Check availability before travelling.',
          ),
          (
            'Who can help with my visit?',
            'Open Visitor Information for directions and the contact details supplied by the Maqam administration. Ask staff about access needs before your journey.',
          ),
        ])
          ExpansionTile(
            key: ValueKey('${item.$1}-${openQuestion == item.$1}'),
            initiallyExpanded: openQuestion == item.$1,
            onExpansionChanged: (value) =>
                setState(() => openQuestion = value ? item.$1 : null),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 20),
            title: AppText(
              item.$1,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            children: [
              Align(alignment: Alignment.centerLeft, child: AppText(item.$2)),
            ],
          ),
      ],
    ),
  );
}

class _HomeFeaturedVideo extends StatelessWidget {
  const _HomeFeaturedVideo();

  static const _videoId = 'xrsTvpbTsO0';

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 800;
      final ml = AppLanguage.of(context) == 'ml';
      final content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.goldText,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          AppText(
            ml ? 'മഖാമിനെ അടുത്തറിയാം' : 'EXPLORE THE MAQAM',
            style: const TextStyle(
              color: AppColors.emerald,
              letterSpacing: 1.6,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: AppText(
              ml
                  ? 'സന്ദർശനത്തിന് മുമ്പ് ഒരു ശാന്ത നിമിഷം.'
                  : 'A quiet moment before your visit.',
              style: TextStyle(
                fontFamily: 'Playfair Display',
                fontSize: compact ? 26 : 34,
                height: 1.2,
                fontWeight: FontWeight.w500,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 14),
          AppText(
            ml
                ? 'ചാവക്കാട്ടെ കീക്കോട്ട് സയ്യിദ് ആറ്റക്കോയ തങ്ങൾ മഖാമും അതിന്റെ ശാന്തമായ പരിസരവും അടുത്തറിയാം.'
                : 'Discover the Maqam and its peaceful surroundings in Chavakkad. A moment for reflection before your journey.',
            style: const TextStyle(
              color: AppColors.muted,
              height: 1.65,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppColors.emerald,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: AppText(
                  ml ? 'ചാവക്കാട്, കേരളം' : 'Chavakkad, Kerala',
                  style: const TextStyle(
                    color: AppColors.emerald,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
      final video = ClipRRect(
        borderRadius: BorderRadius.circular(compact ? 14 : 18),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: ColoredBox(
            color: AppColors.emerald,
            child: youtubePlayer(
              _videoId,
              autoplay: false,
              controls: true,
              loop: true,
              mute: true,
            ),
          ),
        ),
      );
      return Container(
        padding: EdgeInsets.all(compact ? 20 : 32),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.outline),
        ),
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [video, const SizedBox(height: 24), content],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(flex: 4, child: content),
                  const SizedBox(width: 40),
                  Expanded(flex: 6, child: video),
                ],
              ),
      );
    },
  );
}
