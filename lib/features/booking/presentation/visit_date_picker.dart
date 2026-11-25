import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/state/screen_value.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/adaptive_presentation.dart';
import '../../../core/widgets/components.dart';

Future<DateTime?> pickVisitDate({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  required SelectableDayPredicate selectableDayPredicate,
}) {
  if (!SanctuaryLayout.mobile(context)) {
    return pickMaqamDate(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      selectableDayPredicate: selectableDayPredicate,
    );
  }
  final selection = screenValue(initialDate);
  return showMaqamSheet<DateTime>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
        child: Consumer(
          builder: (context, ref, _) {
            final day = ref.watch(selection);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageHeading('Choose a day', eyebrow: 'Visit date'),
                SurfaceCard(
                  padding: 4,
                  child: CalendarDatePicker(
                    initialDate: initialDate,
                    firstDate: firstDate,
                    lastDate: lastDate,
                    selectableDayPredicate: selectableDayPredicate,
                    onDateChanged: ref.read(selection.notifier).set,
                  ),
                ),
                const SizedBox(height: 12),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        VisitClock.dayLabel(VisitClock.dayKey(day)),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const AppText(
                        'Availability is based on the Maqam’s local time.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () => Navigator.of(context).pop(day),
                  label: const AppText('Show available times'),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
