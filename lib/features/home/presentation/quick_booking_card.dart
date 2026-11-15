import 'package:flutter/material.dart';

import 'mobile_quick_booking.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../../booking/domain/booking_models.dart';

/// A presentation of the same live availability and draft used by /book.
/// Authentication, holds and all booking enforcement remain in confirmation.
class QuickBookingCard extends ConsumerStatefulWidget {
  const QuickBookingCard({
    super.key,
    required this.config,
    this.mobileDesign = false,
    this.onContinue,
    this.showViewAll = true,
  });
  final BookingConfiguration config;
  final bool mobileDesign, showViewAll;
  final VoidCallback? onContinue;

  @override
  ConsumerState<QuickBookingCard> createState() => _QuickBookingCardState();
}

class _QuickBookingCardState extends ConsumerState<QuickBookingCard> {
  String? date, slotId;
  int visitors = 1;

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    if (widget.mobileDesign) {
      return MobileQuickBooking(config: config, onContinue: widget.onContinue);
    }
    final dates = config.dates();
    if (!config.bookingEnabled || dates.isEmpty) {
      return const EmptyState(
        title: 'Bookings are currently paused',
        detail: 'Please check again soon.',
      );
    }
    final count = visitors.clamp(1, config.maxVisitorsPerBooking);
    return SurfaceCard(
      borderColor: AppColors.gold,
      padding: 22,
      child: AsyncPanel<Set<String>>(
        value: ref.watch(closedDaysProvider),
        onRetry: () => ref.invalidate(closedDaysProvider),
        builder: (closed) {
          final open = dates.where((d) => !closed.contains(d)).toList();
          if (open.isEmpty) {
            return const EmptyState(
              title: 'No available dates in this booking window.',
            );
          }
          final day = open.contains(date) ? date! : open.first;
          return AsyncPanel<Availability>(
            value: ref.watch(availabilityProvider(day)),
            onRetry: () => ref.invalidate(availabilityProvider(day)),
            builder: (availability) {
              final slots = availability.closed
                  ? <VisitSlot>[]
                  : availability.slots
                        .where((s) => s.status != SlotStatus.past)
                        .toList();
              final selected = slots
                  .where((s) => s.id == slotId && s.accepts(count))
                  .firstOrNull;
              final continueButton = FilledButton.icon(
                key: const ValueKey('quick-continue'),
                onPressed: selected == null
                    ? null
                    : () {
                        ref
                            .read(draftProvider.notifier)
                            .select(selected, count);
                        if (widget.onContinue != null) {
                          widget.onContinue!();
                        } else {
                          context.go('/book/confirmation');
                        }
                      },
                icon: const Icon(Icons.arrow_forward, size: 18),
                label: const AppText('Continue'),
              );
              final dateButton = OutlinedButton.icon(
                key: const ValueKey('quick-date'),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.parse(day),
                    firstDate: DateTime.parse(dates.first),
                    lastDate: DateTime.parse(dates.last),
                    selectableDayPredicate: (d) =>
                        open.contains(VisitClock.dayKey(d)),
                  );
                  if (picked != null && mounted) {
                    setState(() {
                      date = VisitClock.dayKey(picked);
                      slotId = null;
                    });
                  }
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: AppText(VisitClock.dayLabel(day)),
              );
              final counter = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppText(
                    'Number of visitors',
                    style: TextStyle(fontSize: 12),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.outlined(
                        tooltip: tr(context, 'Remove one visitor'),
                        onPressed: count <= 1
                            ? null
                            : () => setState(() => visitors = count - 1),
                        icon: const Icon(Icons.remove),
                      ),
                      SizedBox(
                        width: 48,
                        child: AppText(
                          '$count',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton.outlined(
                        tooltip: tr(context, 'Add one visitor'),
                        onPressed: count >= config.maxVisitorsPerBooking
                            ? null
                            : () => setState(() => visitors = count + 1),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ],
              );
              return LayoutBuilder(
                builder: (context, c) {
                  final wide =
                      c.maxWidth >= 860 &&
                      MediaQuery.textScalerOf(context).scale(1) <= 1.2;
                  final heading = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        color: AppColors.emerald,
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: AppText(
                          'Plan your visit',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                    ],
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (wide)
                        Row(
                          children: [
                            Expanded(child: heading),
                            dateButton,
                            const SizedBox(width: 24),
                            counter,
                            const SizedBox(width: 24),
                            continueButton,
                          ],
                        )
                      else ...[
                        heading,
                        const SizedBox(height: 20),
                        dateButton,
                        const SizedBox(height: 16),
                        counter,
                      ],
                      const SizedBox(height: 14),
                      AppText(
                        '${config.hoursForDate(day)} · ${config.slotDurationMinutes} minutes · India time',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                      const Divider(height: 28),
                      if (availability.closed)
                        AppText(
                          availability.reason.isEmpty
                              ? 'No visits on this date'
                              : availability.reason,
                        )
                      else if (slots.isEmpty)
                        const AppText(
                          'Choose another date to find an available time.',
                        )
                      else if (wide)
                        SizedBox(
                          height: 92,
                          child: ListView.separated(
                            primary: false,
                            scrollDirection: Axis.horizontal,
                            itemCount: slots.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (_, index) => SizedBox(
                              width: (c.maxWidth - 48) / 5,
                              child: _QuickSlot(
                                slot: slots[index],
                                visitors: count,
                                selected: selected?.id == slots[index].id,
                                onTap: () =>
                                    setState(() => slotId = slots[index].id),
                              ),
                            ),
                          ),
                        )
                      else
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: wide ? 154 : 230,
                          ),
                          child: Scrollbar(
                            child: SingleChildScrollView(
                              primary: false,
                              child: LayoutBuilder(
                                builder: (context, space) {
                                  final cols = space.maxWidth >= 850
                                      ? 5
                                      : space.maxWidth >= 600
                                      ? 4
                                      : space.maxWidth >= 290
                                      ? 2
                                      : 1;
                                  return Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      for (final slot in slots)
                                        SizedBox(
                                          width:
                                              (space.maxWidth -
                                                  (cols - 1) * 10) /
                                              cols,
                                          child: _QuickSlot(
                                            slot: slot,
                                            visitors: count,
                                            selected: selected?.id == slot.id,
                                            onTap: () => setState(
                                              () => slotId = slot.id,
                                            ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      if (slotId != null && selected == null)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: AppText(
                            'Your selected time is no longer available for this group. Choose another time.',
                          ),
                        ),
                      if (!wide) ...[
                        const SizedBox(height: 16),
                        continueButton,
                      ],
                      if (widget.showViewAll)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => context.go('/book'),
                            child: const AppText('View all availability'),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _QuickSlot extends StatelessWidget {
  const _QuickSlot({
    required this.slot,
    required this.visitors,
    required this.selected,
    required this.onTap,
  });
  final VisitSlot slot;
  final int visitors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = slot.accepts(visitors);
    final limited = enabled && slot.remaining < slot.capacity;
    final label = switch (slot.status) {
      SlotStatus.available =>
        enabled
            ? '${slot.remaining} places left'
            : 'Not enough places for this group',
      SlotStatus.full => 'Fully booked',
      SlotStatus.blocked => slot.reason.isEmpty ? 'Unavailable' : slot.reason,
      SlotStatus.past => '',
    };
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: enabled ? onTap : null,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(10),
          backgroundColor: selected
              ? AppColors.emerald
              : enabled
              ? AppColors.white
              : AppColors.disabled,
          foregroundColor: selected ? AppColors.ivory : AppColors.emerald,
          side: BorderSide(
            color: selected
                ? AppColors.brass
                : enabled
                ? AppColors.secondary
                : AppColors.outline,
          ),
        ),
        child: Column(
          children: [
            AppText(
              VisitClock.timeLabel(slot.startTime),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (label.isNotEmpty) ...[
              const SizedBox(height: 4),
              AppText(
                limited
                    ? '${tr(context, 'Limited')} · ${tr(context, label)}'
                    : label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: selected
                      ? AppColors.mintStrong
                      : limited
                      ? AppColors.limitedText
                      : enabled
                      ? AppColors.available
                      : AppColors.muted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
