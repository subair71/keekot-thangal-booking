import 'package:keekot_thangal/app/router/mobile_destinations.dart';
import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';

class FaqPage extends ConsumerStatefulWidget {
  const FaqPage({super.key});
  @override
  ConsumerState<FaqPage> createState() => _FaqPageState();
}

class _FaqPageState extends ConsumerState<FaqPage> {
  final _expandedProvider = screenValue<int?>(null);
  @override
  Widget build(BuildContext context) {
    final expanded = ref.watch(_expandedProvider);

    final minutes = ref
        .watch(configurationProvider)
        .asData
        ?.value
        .slotDurationMinutes;
    final mobile = SanctuaryLayout.mobile(context);
    final allQuestions = [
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
    final questions = mobile
        ? [
            allQuestions[1],
            allQuestions[0],
            allQuestions[3],
            allQuestions[2],
            allQuestions[7],
            allQuestions[6],
          ]
        : allQuestions;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return PageContainer(
      width: 840,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeading(
            mobile ? 'Common questions' : 'Frequently Asked Questions',
            eyebrow: mobile ? 'Visitor guide' : 'CLEAR GUIDANCE',
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < questions.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: HomeColors.outline),
                  borderRadius: BorderRadius.circular(18),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Semantics(
                      button: true,
                      expanded: expanded == i,
                      child: InkWell(
                        onTap: () => ref
                            .read(_expandedProvider.notifier)
                            .set(expanded == i ? null : i),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Expanded(
                                child: AppText(
                                  questions[i].$1,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              AnimatedRotation(
                                turns: expanded == i ? .5 : 0,
                                duration: duration,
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
                      duration: duration,
                      child: expanded == i
                          ? Padding(
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                              child: AppText(
                                questions[i].$2,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          if (mobile)
            OutlinedButton.icon(
              onPressed: () => openDestination(context, '/contact'),
              icon: const Icon(Icons.mail_outline),
              label: const AppText('Contact us'),
            ),
        ],
      ),
    );
  }
}
