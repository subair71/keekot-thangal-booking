import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/state/screen_value.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import 'visit_form_state.dart';

class VisitCalendarPage extends ConsumerStatefulWidget {
  const VisitCalendarPage({super.key});

  @override
  ConsumerState<VisitCalendarPage> createState() => _VisitCalendarPageState();
}

class _VisitCalendarPageState extends ConsumerState<VisitCalendarPage> {
  final _draft = screenValue<String?>(null);

  void close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/book');
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = ref.watch(_draft) ?? ref.watch(visitSelectionProvider).day;
    final closed = ref.watch(closedDaysProvider).asData?.value ?? <String>{};
    return PageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: PageHeading('Choose a day', eyebrow: 'Visit date'),
              ),
              IconButton(
                tooltip: tr(context, 'Close'),
                onPressed: close,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          AsyncPanel(
            value: ref.watch(configurationProvider),
            onRetry: () => ref.invalidate(configurationProvider),
            builder: (config) {
              final dates = config.dates();
              final offered = dates
                  .where((date) => !closed.contains(date))
                  .toSet();
              if (!config.bookingEnabled || offered.isEmpty) {
                return const EmptyState(
                  title: 'No available dates in this booking window.',
                );
              }
              final selected = day != null && offered.contains(day)
                  ? day
                  : offered.first;
              final date = DateTime.parse(selected);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SurfaceCard(
                    padding: 4,
                    child: CalendarDatePicker(
                      initialDate: date,
                      firstDate: DateTime.parse(dates.first),
                      lastDate: DateTime.parse(dates.last),
                      currentDate: DateTime.parse(VisitClock.today()),
                      selectableDayPredicate: (value) =>
                          offered.contains(VisitClock.dayKey(value)),
                      onDateChanged: (value) => ref
                          .read(_draft.notifier)
                          .set(VisitClock.dayKey(value)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SurfaceCard(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: .06),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 19),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat.MMMMEEEEd(
                                  AppLanguage.of(context),
                                ).format(date),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const AppText(
                                'Availability is based on the Maqam’s local time.',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () {
                      ref
                          .read(visitSelectionProvider.notifier)
                          .chooseDate(selected);
                      close();
                    },
                    label: const AppText('Show available times'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
