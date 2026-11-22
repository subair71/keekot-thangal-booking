import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../../../core/widgets/visitor_design.dart';
import '../domain/booking_models.dart';
import 'slot_card.dart';

class MobileVisitSlots extends ConsumerWidget {
  const MobileVisitSlots({
    super.key,
    required this.day,
    required this.config,
    required this.visitors,
    required this.period,
    required this.selectedId,
    required this.changeVisitors,
    required this.changePeriod,
    required this.selectSlot,
    required this.continueBooking,
    required this.continueKey,
    required this.continueFocus,
  });
  final GlobalKey continueKey;
  final FocusNode continueFocus;
  final String day, period;
  final String? selectedId;
  final BookingConfiguration config;
  final int visitors;
  final ValueChanged<int> changeVisitors;
  final ValueChanged<String> changePeriod, selectSlot;
  final ValueChanged<VisitSlot> continueBooking;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      Container(
        decoration: VisitorInk.panel(),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    'Number of visitors',
                    style: VisitorInk.body(12, VisitorInk.ink, FontWeight.w700),
                  ),
                  AppText(
                    'One pass covers the visitors on your booking',
                    style: VisitorInk.body(10, VisitorInk.muted),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: tr(context, 'Remove one visitor'),
              onPressed: visitors > 1
                  ? () => changeVisitors(visitors - 1)
                  : null,
              icon: const Icon(Icons.remove),
            ),
            Text('$visitors'),
            IconButton(
              tooltip: tr(context, 'Add one visitor'),
              onPressed: visitors < config.maxVisitorsPerBooking
                  ? () => changeVisitors(visitors + 1)
                  : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ),
      Row(
        children: [
          Expanded(
            child: AppText(
              '${config.slotDurationMinutes} minutes per slot',
              style: VisitorInk.body(12, VisitorInk.ink, FontWeight.w700),
            ),
          ),
          const Text('IST', style: TextStyle(fontSize: 10)),
        ],
      ),
      Wrap(
        spacing: 5,
        runSpacing: 3,
        children: [
          for (final name in const [
            'All times',
            'Morning',
            'Afternoon',
            'Evening',
          ])
            ChoiceChip(
              label: AppText(name, style: const TextStyle(fontSize: 11)),
              selected: period == name,
              onSelected: (_) => changePeriod(name),
            ),
        ],
      ),
      AsyncPanel(
        value: ref.watch(availabilityProvider(day)),
        onRetry: () => ref.invalidate(availabilityProvider(day)),
        builder: (data) {
          if (data.closed) {
            return EmptyState(
              title: 'No visits on this date',
              detail: data.reason,
            );
          }
          final slots = data.slots.where((s) {
            final hour = int.parse(s.startTime.split(':').first);
            return period == 'All times' ||
                period ==
                    (hour < 12
                        ? 'Morning'
                        : hour < 16
                        ? 'Afternoon'
                        : 'Evening');
          });
          final chosen = slots
              .where((s) => s.id == selectedId && s.accepts(visitors))
              .firstOrNull;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              if (slots.isEmpty) const AppText('No available slots'),
              LayoutBuilder(
                builder: (context, c) {
                  final cols = MediaQuery.textScalerOf(context).scale(12) > 20
                      ? 1
                      : 2;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in slots)
                        SizedBox(
                          width: (c.maxWidth - (cols - 1) * 8) / cols,
                          child: SlotCard(
                            slot: s,
                            selected: s.id == chosen?.id,
                            visitors: visitors,
                            onSelect: () => selectSlot(s.id),
                          ),
                        ),
                    ],
                  );
                },
              ),
              AppText(
                'After mobile verification, your places are held for 5 minutes while you confirm.',
                style: VisitorInk.body(11, VisitorInk.muted),
              ),
              FilledButton(
                key: continueKey,
                focusNode: continueFocus,
                onPressed: chosen == null
                    ? null
                    : () => continueBooking(chosen),
                child: const AppText('Continue'),
              ),
            ],
          );
        },
      ),
    ],
  );
}
