import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../../booking/domain/booking_models.dart';
import '../../booking/presentation/visit_form_state.dart';

class MobileQuickBooking extends ConsumerWidget {
  const MobileQuickBooking({super.key, required this.config, this.onContinue});
  final BookingConfiguration config;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dates = config.dates();
    if (!config.bookingEnabled || dates.isEmpty) {
      return const EmptyState(
        title: 'Bookings are currently paused',
        detail: 'Please check again soon.',
      );
    }
    final selection = ref.watch(visitSelectionProvider);
    final controller = ref.read(visitSelectionProvider.notifier);
    final count = selection.visitors.clamp(1, config.maxVisitorsPerBooking);
    return AsyncPanel(
      value: ref.watch(closedDaysProvider),
      onRetry: () => ref.invalidate(closedDaysProvider),
      builder: (closed) {
        final open = dates.where((day) => !closed.contains(day));
        if (open.isEmpty) {
          return const EmptyState(
            title: 'No available dates in this booking window.',
          );
        }
        final day = open.contains(selection.day) ? selection.day! : open.first;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: VisitColors.border),
              ),
              child: const Row(
                children: [
                  Emblem(size: 36),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'Plan Visit',
                          style: TextStyle(
                            fontSize: 11,
                            color: VisitColors.muted,
                          ),
                        ),
                        AppText(
                          'Sayyid Ali Noufal Thangal',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: VisitColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const AppText('Select date', style: VisitColors.heading),
            _DateStrip(
              dates: dates,
              day: day,
              closed: closed,
              onSelect: controller.selectDay,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: AppText(
                    'Number of visitors',
                    style: TextStyle(
                      color: VisitColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: tr(context, 'Remove one visitor'),
                  onPressed: count > 1
                      ? () => controller.setVisitors(count - 1)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Semantics(liveRegion: true, child: Text('$count')),
                IconButton(
                  tooltip: tr(context, 'Add one visitor'),
                  onPressed: count < config.maxVisitorsPerBooking
                      ? () => controller.setVisitors(count + 1)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AsyncPanel<Availability>(
              value: ref.watch(availabilityProvider(day)),
              onRetry: () => ref.invalidate(availabilityProvider(day)),
              builder: (availability) {
                if (availability.closed) {
                  return EmptyState(
                    title: 'No visits on this date',
                    detail: availability.reason,
                  );
                }
                final slots = availability.slots
                    .where((s) => s.status != SlotStatus.past)
                    .toList();
                final selected = slots
                    .where(
                      (s) =>
                          s.visitDate == day &&
                          s.id == selection.slotId &&
                          s.accepts(count),
                    )
                    .firstOrNull;
                final available = slots.any((s) => s.accepts(count));
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const AppText(
                          'Select time',
                          style: VisitColors.heading,
                        ),
                        if (available)
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                size: 9,
                                color: AppColors.available,
                              ),
                              SizedBox(width: 6),
                              AppText('Available'),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (!available)
                      const AppText(
                        'No available time for this group. Try another date or adjust the number of visitors.',
                      ),
                    if (slots.isNotEmpty)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight:
                              230 * MediaQuery.textScalerOf(context).scale(1),
                        ),
                        child: SingleChildScrollView(
                          key: ValueKey('times-$day'),
                          primary: false,
                          child: LayoutBuilder(
                            builder: (context, bounds) {
                              final columns =
                                  ((bounds.maxWidth + 6) /
                                          (92 *
                                              MediaQuery.textScalerOf(
                                                context,
                                              ).scale(1)))
                                      .floor()
                                      .clamp(1, 3);
                              return Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final slot in slots)
                                    SizedBox(
                                      width:
                                          (bounds.maxWidth -
                                              6 * (columns - 1)) /
                                          columns,
                                      child: _TimeButton(
                                        slot: slot,
                                        count: count,
                                        selected: selected?.id == slot.id,
                                        onTap: () =>
                                            controller.selectTime(day, slot.id),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    AppText(
                      'Please arrive ${config.arrivalMinutes} minutes early and keep your pass ready.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: VisitColors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (selected != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: VisitColors.tint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Semantics(
                          liveRegion: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppText(
                                'Your selected visit',
                                style: TextStyle(fontSize: 12),
                              ),
                              Text(
                                '${DateFormat.MMMEd(AppLanguage.of(context)).format(DateTime.parse(day))} · ${VisitClock.timeLabel(selected.startTime)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                  color: VisitColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (selection.day == day && selection.slotId != null)
                      const AppText(
                        'Your selected time is no longer available for this group. Choose another time.',
                      ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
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
                      style: FilledButton.styleFrom(
                        backgroundColor: VisitColors.primary,
                        minimumSize: const Size(48, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.arrow_forward),
                      label: const AppText('Continue'),
                    ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _DateStrip extends StatelessWidget {
  const _DateStrip({
    required this.dates,
    required this.day,
    required this.closed,
    required this.onSelect,
  });
  final List<String> dates;
  final String day;
  final Set<String> closed;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final locale = AppLanguage.of(context);
    return LayoutBuilder(
      builder: (context, bounds) {
        final perPage =
            (bounds.maxWidth / (45 * MediaQuery.textScalerOf(context).scale(1)))
                .floor()
                .clamp(1, 7);
        final start = dates.indexOf(day) ~/ perPage * perPage;
        final visible = dates.skip(start).take(perPage);
        final previous = dates
            .take(start)
            .where((d) => !closed.contains(d))
            .lastOrNull;
        final next = dates
            .skip(start + perPage)
            .where((d) => !closed.contains(d))
            .firstOrNull;
        return Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: tr(context, 'Previous dates'),
                  onPressed: previous == null ? null : () => onSelect(previous),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    DateFormat.yMMMM(locale).format(DateTime.parse(day)),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: VisitColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: tr(context, 'Next dates'),
                  onPressed: next == null ? null : () => onSelect(next),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final d in visible)
                  SizedBox(
                    width: bounds.maxWidth / perPage,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Semantics(
                        selected: d == day,
                        label: tr(context, VisitClock.dayLabel(d)),
                        child: TextButton(
                          key: ValueKey('mobile-date-$d'),
                          onPressed: closed.contains(d)
                              ? null
                              : () => onSelect(d),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 1,
                            ),
                            minimumSize: const Size(0, 48),
                            foregroundColor: d == day
                                ? AppColors.ivory
                                : VisitColors.ink,
                            backgroundColor: d == day
                                ? VisitColors.primary
                                : VisitColors.tint,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                DateFormat.E(locale).format(DateTime.parse(d)),
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 11),
                              ),
                              Text(
                                '${DateTime.parse(d).day}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 17,
                                ),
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
        );
      },
    );
  }
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.slot,
    required this.count,
    required this.selected,
    required this.onTap,
  });
  final VisitSlot slot;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final enabled = slot.accepts(count);
    final status = enabled
        ? 'Available'
        : switch (slot.status) {
            SlotStatus.full => 'Fully booked',
            SlotStatus.blocked => slot.reason.isEmpty ? 'Closed' : slot.reason,
            _ => 'Not enough places for this group',
          };
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      excludeSemantics: true,
      label: '${tr(context, slot.label)}. ${tr(context, status)}',
      onTap: enabled ? onTap : null,
      child: OutlinedButton(
        key: ValueKey('time-${slot.id}'),
        onPressed: enabled ? onTap : null,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
          backgroundColor: selected
              ? VisitColors.primary
              : enabled
              ? AppColors.ivory
              : AppColors.disabled,
          foregroundColor: selected ? AppColors.ivory : VisitColors.ink,
          side: BorderSide(
            color: selected ? AppColors.brass : AppColors.outline,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: AppText(
          VisitClock.timeLabel(slot.startTime),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
