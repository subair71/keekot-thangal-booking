import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/adaptive_presentation.dart';
import '../../../core/widgets/components.dart';
import '../../booking/domain/booking_models.dart';
import '../../booking/presentation/mobile_visit_controls.dart';
import '../../booking/presentation/slot_card.dart';

class MobileVisitSelection {
  const MobileVisitSelection({this.date, this.slotId, this.visitors = 2});
  final String? date, slotId;
  final int visitors;
}

class MobileVisitController extends Notifier<MobileVisitSelection> {
  @override
  MobileVisitSelection build() => const MobileVisitSelection();
  void date(String value) =>
      state = MobileVisitSelection(date: value, visitors: state.visitors);
  void slot(String day, String id) => state = MobileVisitSelection(
    date: day,
    slotId: id,
    visitors: state.visitors,
  );
  void visitors(int count) => state = MobileVisitSelection(
    date: state.date,
    slotId: state.slotId,
    visitors: count,
  );
}

final mobileVisitSelectionProvider =
    NotifierProvider<MobileVisitController, MobileVisitSelection>(
      MobileVisitController.new,
    );

/// A six-slot preview of the same live availability used by the full calendar.
class MobileQuickBooking extends ConsumerWidget {
  const MobileQuickBooking({super.key, required this.config, this.onContinue});
  final BookingConfiguration config;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mobileVisitSelectionProvider);
    final controller = ref.read(mobileVisitSelectionProvider.notifier);
    final count = state.visitors.clamp(1, config.maxVisitorsPerBooking);
    final dates = config.dates();
    if (!config.bookingEnabled || dates.isEmpty) {
      return const SingleChildScrollView(
        child: EmptyState(
          title: 'Bookings are currently paused',
          detail: 'Please check again soon.',
        ),
      );
    }
    final closedDays = ref.watch(closedDaysProvider);
    final panel = AsyncPanel<Set<String>>(
      value: closedDays.isLoading
          ? const AsyncLoading<Set<String>>()
          : closedDays,
      onRetry: () => ref.invalidate(closedDaysProvider),
      builder: (closed) {
        final open = dates.where((day) => !closed.contains(day)).toList();
        if (open.isEmpty) {
          return const SingleChildScrollView(
            child: EmptyState(
              title: 'No available dates in this booking window.',
            ),
          );
        }
        final day = open.contains(state.date) ? state.date! : open.first;
        final current = ref.watch(availabilityProvider(day));
        // A refresh or failed stream must not leave a stale Continue action.
        final availability = !current.isLoading && !current.hasError
            ? current.asData?.value
            : null;
        final slots = availability == null || availability.closed
            ? <VisitSlot>[]
            : availability.slots
                  .where((slot) => slot.status != SlotStatus.past)
                  .toList();
        final selected = slots
            .where(
              (slot) =>
                  slot.accepts(count) &&
                  state.date == day &&
                  slot.visitDate == day &&
                  slot.id == state.slotId,
            )
            .firstOrNull;
        final invalidSelection =
            state.slotId != null &&
            selected == null &&
            availability != null &&
            !availability.closed;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _DateButton(
              day: day,
              dates: dates,
              open: open,
              onChanged: controller.date,
            ),
            MobileVisitDays(
              dates: dates,
              day: day,
              closed: closed,
              onChanged: controller.date,
            ),
            const SizedBox(height: 8),
            MobileVisitorCount(
              count: count,
              maximum: config.maxVisitorsPerBooking,
              onChanged: controller.visitors,
            ),
            const SizedBox(height: 10),
            const Row(
              children: [
                Expanded(
                  child: AppText(
                    'Available times',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
                Text('IST', style: TextStyle(fontSize: 10)),
              ],
            ),
            const SizedBox(height: 6),
            current.when(
              skipLoadingOnRefresh: false,
              skipLoadingOnReload: false,
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator.adaptive()),
              ),
              error: (error, _) {
                final message = EmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: failureMessage(error),
                  action: OutlinedButton.icon(
                    onPressed: () => ref.invalidate(availabilityProvider(day)),
                    icon: const Icon(Icons.refresh),
                    label: const AppText('Try again'),
                  ),
                );
                return message;
              },
              data: (value) => _SlotGrid(
                visitors: count,
                day: day,
                slots: [
                  ...slots.take(6),
                  if (selected != null && !slots.take(6).contains(selected))
                    selected,
                ],
                selected: selected,
                invalidSelection: invalidSelection,
                closed: value.closed,
                reason: value.reason,
                onSelected: (slot) => controller.slot(day, slot.id),
              ),
            ),
            SizedBox(
              key: const ValueKey('mobile-booking-footer'),
              child: FilledButton.icon(
                key: const ValueKey('quick-continue'),
                onPressed: selected == null
                    ? null
                    : () {
                        ref
                            .read(draftProvider.notifier)
                            .select(selected, count);
                        if (onContinue != null) {
                          onContinue!();
                        } else {
                          context.go('/book/confirmation');
                        }
                      },
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: const AppText('Continue'),
              ),
            ),
          ],
        );
      },
    );
    return closedDays.isLoading || closedDays.hasError
        ? SingleChildScrollView(child: panel)
        : panel;
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.day,
    required this.dates,
    required this.open,
    required this.onChanged,
  });
  final String day;
  final List<String> dates, open;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tr(context, 'Select date'),
    child: Semantics(
      label: tr(context, 'Select date'),
      child: OutlinedButton(
        key: const ValueKey('quick-date'),
        onPressed: () async {
          final picked = await pickMaqamDate(
            context: context,
            initialDate: DateTime.parse(day),
            firstDate: DateTime.parse(dates.first),
            lastDate: DateTime.parse(dates.last),
            selectableDayPredicate: (date) =>
                open.contains(VisitClock.dayKey(date)),
          );
          if (picked != null && context.mounted) {
            final next = VisitClock.dayKey(picked);
            if (next != day) onChanged(next);
          }
        },
        style: OutlinedButton.styleFrom(
          side: BorderSide.none,
          padding: EdgeInsets.zero,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                DateFormat.yMMMM(
                  AppLanguage.of(context),
                ).format(DateTime.parse(day)),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.calendar_month_outlined, size: 15),
            const SizedBox(width: 4),
            const AppText('Calendar', style: TextStyle(fontSize: 11)),
          ],
        ),
      ),
    ),
  );
}

class _SlotGrid extends StatelessWidget {
  const _SlotGrid({
    required this.day,
    required this.slots,
    required this.visitors,
    required this.selected,
    required this.invalidSelection,
    required this.closed,
    required this.reason,
    required this.onSelected,
  });
  final String day, reason;
  final int visitors;
  final List<VisitSlot> slots;
  final VisitSlot? selected;
  final bool invalidSelection, closed;
  final ValueChanged<VisitSlot> onSelected;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (invalidSelection)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Semantics(
            liveRegion: true,
            child: AppText(
              'Your selected time is no longer available for this group. Choose another time.',
              style: TextStyle(fontSize: 12, color: AppColors.error),
            ),
          ),
        ),
      if (closed || slots.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: AppText(
            closed
                ? (reason.isEmpty ? 'No visits on this date' : reason)
                : 'Choose another date to find an available time.',
          ),
        ),
      if (!closed && slots.isNotEmpty)
        LayoutBuilder(
          builder: (context, c) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final columns = (c.maxWidth / (78 * scale)).floor().clamp(1, 3);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                key: ValueKey('mobile-slots-$day'),
                spacing: 6,
                runSpacing: 5,
                children: [
                  for (final slot in slots)
                    SizedBox(
                      width: (c.maxWidth - 6 * (columns - 1)) / columns,
                      child: SlotCard(
                        key: ValueKey('mobile-slot-${slot.id}'),
                        slot: slot,
                        visitors: visitors,
                        selected: selected?.id == slot.id,
                        onSelect: () => onSelected(slot),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
    ],
  );
}
