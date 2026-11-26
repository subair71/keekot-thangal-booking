import 'package:go_router/go_router.dart';
import '../../../app/theme/app_theme.dart';
import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import 'dart:async';

import '../../../core/localization/app_language.dart';
import 'admin_date_hours.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/widgets/components.dart';
import '../../../core/utils/visit_clock.dart';
import '../../booking/domain/booking_models.dart';
import '../domain/schedule_changes.dart';
import '../data/slot_closures.dart';

class AdminSlots extends ConsumerStatefulWidget {
  const AdminSlots({super.key});
  @override
  ConsumerState<AdminSlots> createState() => _AdminSlotsState();
}

class _AdminSlotsState extends ConsumerState<AdminSlots> {
  final form = GlobalKey<FormState>();
  final reason = TextEditingController(), capacity = TextEditingController();
  final _datesProvider = screenValue<Set<String>>(<String>{VisitClock.today()});
  final _selectedStartsProvider = screenValue<Set<String>>(<String>{});
  final _blockedProvider = screenValue<bool>(true);
  final _wholeDayProvider = screenValue<bool>(false);
  final _busyProvider = screenValue<bool>(false);
  final _resultProvider = screenValue<String?>(null);
  final _failedProvider = screenValue<List<Map<String, dynamic>>>([]);
  late final _scheduleTime = Provider.autoDispose<int>(
    (ref) => ref.watch(adminScheduleClockProvider)().millisecondsSinceEpoch,
  );
  Timer? expiryTimer;
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) ref.invalidate(_scheduleTime);
      },
    );
  }

  void refreshAtNextSlot(List<VisitSlot> slots, int now) {
    expiryTimer?.cancel();
    if (slots.isEmpty) return;
    final next = slots
        .map((slot) => slot.startAt)
        .reduce((a, b) => a < b ? a : b);
    expiryTimer = Timer(Duration(milliseconds: next - now), () {
      if (mounted) ref.invalidate(_scheduleTime);
    });
  }

  @override
  void dispose() {
    expiryTimer?.cancel();
    lifecycle.dispose();
    reason.dispose();
    capacity.dispose();
    super.dispose();
  }

  Future<void> addDates(bool range) async {
    final today = DateTime.parse(VisitClock.today());
    final last = today.add(const Duration(days: 30));
    if (range) {
      final picked = await pickMaqamDateRange(
        context: context,
        firstDate: today,
        lastDate: last,
      );
      if (picked == null || !mounted) return;

      ref.read(_datesProvider.notifier).set({
        ...ref.read(_datesProvider),
        for (
          var d = picked.start;
          !d.isAfter(picked.end);
          d = DateTime(d.year, d.month, d.day + 1)
        )
          VisitClock.dayKey(d),
      });
    } else {
      final picked = await pickMaqamDate(
        context: context,
        initialDate: today,
        firstDate: today,
        lastDate: last,
      );
      if (picked != null && mounted) {
        ref.read(_datesProvider.notifier).set({
          ...ref.read(_datesProvider),
          VisitClock.dayKey(picked),
        });
      }
    }
  }

  Future<void> apply(List<Map<String, dynamic>> changes) async {
    if (ref.read(_busyProvider) || changes.isEmpty) return;

    ref.read(_busyProvider.notifier).set(true);
    ref.read(_resultProvider.notifier).set(null);
    ref.read(_failedProvider.notifier).set([]);

    var completed = 0;
    final errors = <String>[];
    final failures = <Map<String, dynamic>>[];
    final repository = ref.read(adminRepositoryProvider);
    for (final change in changes) {
      try {
        await repository.updateSlots(change);
        ref.invalidate(adminSlotBlocksProvider(change['visitDate'] as String));
        completed++;
      } catch (e) {
        failures.add(change);
        final period = change['wholeDay'] == true
            ? 'whole day'
            : '${change['startTime']}–${change['endTime']}';
        errors.add('${change['visitDate']} · $period: ${failureMessage(e)}');
      }
    }
    if (!mounted) return;
    for (final change in changes) {
      ref.invalidate(availabilityProvider(change['visitDate'] as String));
    }
    ref.invalidate(closedDaysProvider);
    ref.invalidate(adminDashboardProvider);

    ref.read(_busyProvider.notifier).set(false);
    ref.read(_failedProvider.notifier).set(failures);
    ref
        .read(_resultProvider.notifier)
        .set(
          errors.isEmpty
              ? 'All selected dates and slots have been updated.'
              : '$completed of ${changes.length} schedule changes saved.\n${errors.join('\n')}',
        );
  }

  void save(BookingConfiguration config) {
    if (!form.currentState!.validate()) return;
    final now = ref.read(adminScheduleClockProvider)().millisecondsSinceEpoch;
    final changes = [
      for (final day in ref.read(_datesProvider))
        ...scheduleChanges(
          dates: {day},
          slots: upcomingScheduleSlots(day, config, now),
          selectedStarts: ref.read(_selectedStartsProvider),
          wholeDay: ref.read(_wholeDayProvider),
          blocked: ref.read(_blockedProvider),
          reason: reason.text,
          capacity: int.tryParse(capacity.text.trim()),
        ),
    ];
    if (ref.read(_datesProvider).isEmpty || changes.isEmpty) {
      showMessage(
        context,
        'Select at least one date and, unless blocking whole days, one time slot.',
      );
      return;
    }
    apply(changes);
  }

  void refreshAvailability() {
    ref.invalidate(closedDaysProvider);
    for (final day in ref.read(_datesProvider)) {
      ref.invalidate(adminSlotBlocksProvider(day));
      ref.invalidate(availabilityProvider(day));
    }
  }

  Widget slotGrid(
    String day,
    List<VisitSlot> planned,
    Set<String> closures,
    Map<String, String> savedBlocks, {
    Availability? availability,
    String? restriction,
  }) {
    final live = {
      for (final slot in availability?.slots ?? <VisitSlot>[]) slot.id: slot,
    };
    final visible = planned
        .where((slot) => live[slot.id]?.status != SlotStatus.past)
        .toList();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (visible.isEmpty) const AppText('No upcoming slots on this date.'),
        for (final slot in visible)
          Builder(
            builder: (context) {
              final current = live[slot.id];
              final isBlocked =
                  closures.contains(day) ||
                  availability?.closed == true ||
                  savedBlocks.containsKey(slot.id) ||
                  current?.status == SlotStatus.blocked;
              final status = isBlocked
                  ? 'Blocked'
                  : restriction ??
                        switch (current?.status) {
                          SlotStatus.available => 'Available',
                          SlotStatus.full => 'Full',
                          _ => 'Unavailable',
                        };
              return Tooltip(
                message:
                    savedBlocks[slot.id] ??
                    (availability?.closed == true
                        ? availability!.reason
                        : current?.reason ?? ''),
                child: FilterChip(
                  key: ValueKey(slot.id),
                  avatar: Icon(
                    isBlocked
                        ? Icons.lock_outline
                        : status == 'Available'
                        ? Icons.check_circle_outline
                        : Icons.event_busy_outlined,
                  ),
                  backgroundColor: isBlocked
                      ? Theme.of(context).colorScheme.errorContainer
                      : null,
                  label: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(slot.label),
                      AppText(status),
                      if (!isBlocked && restriction == null && current != null)
                        AppText('${current.remaining} places left'),
                    ],
                  ),
                  selected: ref
                      .read(_selectedStartsProvider)
                      .contains(slot.startTime),
                  onSelected: ref.read(_busyProvider)
                      ? null
                      : (value) {
                          if (value) {
                            ref.read(_selectedStartsProvider.notifier).set({
                              ...ref.read(_selectedStartsProvider),
                              slot.startTime,
                            });
                          } else {
                            ref
                                .read(_selectedStartsProvider.notifier)
                                .set(
                                  ref.read(_selectedStartsProvider).difference({
                                    slot.startTime,
                                  }),
                                );
                          }
                        },
                ),
              );
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final dates = ref.watch(_datesProvider);
    final selectedStarts = ref.watch(_selectedStartsProvider);
    final blocked = ref.watch(_blockedProvider);
    final wholeDay = ref.watch(_wholeDayProvider);
    final busy = ref.watch(_busyProvider);
    final result = ref.watch(_resultProvider);
    final failed = ref.watch(_failedProvider);
    return AsyncPanel(
      value: ref.watch(configurationProvider),
      onRetry: () => ref.invalidate(configurationProvider),
      builder: (config) {
        final now = ref.watch(_scheduleTime);
        final sortedDates = dates.toList()..sort();
        final slotsByDate = {
          for (final day in sortedDates)
            day: upcomingScheduleSlots(day, config, now),
        };
        final slots = slotsByDate.values.expand((items) => items).toList();
        refreshAtNextSlot(slots, now);
        final closedDays = ref.watch(closedDaysProvider);
        final blocksByDate = {
          for (final day in sortedDates)
            day: ref.watch(adminSlotBlocksProvider(day)),
        };
        final indiaNow = DateTime.fromMillisecondsSinceEpoch(
          now,
          isUtc: true,
        ).add(const Duration(hours: 5, minutes: 30));
        final bookingDates = config.dates(indiaNow).toSet();
        final availabilityByDate = {
          for (final day in sortedDates)
            if (config.bookingEnabled && bookingDates.contains(day))
              day: ref.watch(adminSlotStatusProvider(day)),
        };
        final scheduleReady =
            closedDays.asData != null &&
            blocksByDate.values.every((value) => value.asData != null) &&
            availabilityByDate.values.every((value) => value.asData != null);
        if (SanctuaryLayout.mobile(context) &&
            result != null &&
            failed.isNotEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeading('Change results', eyebrow: 'Schedule update'),
              SurfaceCard(child: AppText(result)),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: busy ? null : () => apply(List.of(failed)),
                icon: const Icon(Icons.refresh),
                label: const AppText('Retry failed changes'),
              ),
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () {
                        ref.read(_resultProvider.notifier).set(null);
                      },
                child: const AppText('Back to availability'),
              ),
            ],
          );
        }
        return TwoColumn(
          main: SurfaceCard(
            child: LocalizedForm(
              formKey: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (SanctuaryLayout.mobile(context))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            context.push('/admin/slots?view=hours'),
                        icon: const Icon(Icons.schedule),
                        label: const AppText('Hours for a specific date'),
                      ),
                    ),
                  if (!SanctuaryLayout.mobile(context))
                    AppText(
                      'Block dates & slots',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: busy ? null : refreshAvailability,
                      icon: const Icon(Icons.refresh),
                      label: const AppText('Refresh availability'),
                    ),
                  ),
                  const AppText(
                    'Availability includes confirmed visitors and active booking holds.',
                  ),
                  const SizedBox(height: 20),
                  AppText(
                    '1. Select dates (${dates.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: busy ? null : () => addDates(false),
                        icon: const Icon(Icons.calendar_today),
                        label: const AppText('Add a date'),
                      ),
                      OutlinedButton.icon(
                        onPressed: busy ? null : () => addDates(true),
                        icon: const Icon(Icons.date_range),
                        label: const AppText('Add date range'),
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => ref.read(_datesProvider.notifier).set({}),
                        child: const AppText('Clear dates'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final day in sortedDates)
                        InputChip(
                          label: Text(
                            '${tr(context, VisitClock.dayLabel(day))}'
                            '${closedDays.asData?.value.contains(day) == true ? ' · ${tr(context, 'Blocked')}' : ''}',
                          ),
                          onDeleted: busy
                              ? null
                              : () => ref
                                    .read(_datesProvider.notifier)
                                    .set(dates.difference({day})),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const AppText('Entire selected days'),
                    subtitle: const AppText(
                      'Apply to every slot on each selected date.',
                    ),
                    value: wholeDay,
                    onChanged: busy
                        ? null
                        : (v) => ref.read(_wholeDayProvider.notifier).set(v),
                  ),
                  if (!wholeDay) ...[
                    const SizedBox(height: 12),
                    AppText(
                      '2. Select time slots',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const AppText(
                      'Choose any combination. These slots apply to every selected date.',
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => ref
                                    .read(_selectedStartsProvider.notifier)
                                    .set({
                                      ...selectedStarts,
                                      ...slots.map((s) => s.startTime),
                                    }),
                          child: const AppText('Select all slots'),
                        ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => ref
                                    .read(_selectedStartsProvider.notifier)
                                    .set({}),
                          child: const AppText('Clear slots'),
                        ),
                      ],
                    ),
                    AsyncPanel(
                      value: closedDays,
                      onRetry: () => ref.invalidate(closedDaysProvider),
                      builder: (closures) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final day in sortedDates) ...[
                            const SizedBox(height: 12),
                            AppText(
                              VisitClock.dayLabel(day),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            AsyncPanel(
                              value: blocksByDate[day]!,
                              onRetry: () =>
                                  ref.invalidate(adminSlotBlocksProvider(day)),
                              builder: (savedBlocks) {
                                final availability = availabilityByDate[day];
                                if (availability == null) {
                                  return slotGrid(
                                    day,
                                    slotsByDate[day]!,
                                    closures,
                                    savedBlocks,
                                    restriction: config.bookingEnabled
                                        ? 'Outside booking window'
                                        : 'Bookings are currently paused',
                                  );
                                }
                                return AsyncPanel(
                                  value: availability,
                                  onRetry: () =>
                                      ref.invalidate(availabilityProvider(day)),
                                  builder: (current) => slotGrid(
                                    day,
                                    slotsByDate[day]!,
                                    closures,
                                    savedBlocks,
                                    availability: current,
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SanctuaryChoices<bool>(
                    options: const {true: 'Block', false: 'Reopen'},
                    value: blocked,
                    onChanged: busy
                        ? null
                        : (value) =>
                              ref.read(_blockedProvider.notifier).set(value),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    style: SanctuaryLayout.inputStyle(context),
                    controller: reason,
                    enabled: !busy,
                    maxLength: 200,
                    decoration: InputDecoration(
                      label: AppText('Reason'),
                      hintText: tr(
                        context,
                        'Prayer time, maintenance, holiday…',
                      ),
                    ),
                    validator: (v) => blocked && (v == null || v.trim().isEmpty)
                        ? tr(context, 'Enter a reason visitors can understand.')
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    style: SanctuaryLayout.inputStyle(context),
                    controller: capacity,
                    enabled: !busy,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      label: AppText('Capacity (optional)'),
                      helperText: tr(
                        context,
                        'Leave empty to keep each slot’s capacity.',
                      ),
                    ),
                    validator: (v) =>
                        v == null ||
                            v.trim().isEmpty ||
                            ((int.tryParse(v.trim()) ?? 0) >= 1 &&
                                (int.tryParse(v.trim()) ?? 0) <= 500)
                        ? null
                        : tr(context, 'Enter 1–500.'),
                  ),
                  const SizedBox(height: 24),
                  AppText(
                    wholeDay
                        ? '${dates.length} entire days selected'
                        : '${dates.length} dates · ${slots.where((s) => selectedStarts.contains(s.startTime)).length} upcoming slots selected',
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: busy || !scheduleReady
                        ? null
                        : () => save(config),
                    child: AppText(
                      busy
                          ? 'Saving…'
                          : blocked
                          ? 'Block selected dates / slots'
                          : 'Reopen selected dates / slots',
                    ),
                  ),
                  if (result != null) ...[
                    const SizedBox(height: 16),
                    Semantics(liveRegion: true, child: AppText(result)),
                    if (failed.isNotEmpty)
                      OutlinedButton(
                        onPressed: busy ? null : () => apply(List.of(failed)),
                        child: const AppText('Retry failed changes'),
                      ),
                  ],
                ],
              ),
            ),
          ),
          aside: Column(
            children: [
              if (!SanctuaryLayout.mobile(context))
                AdminDateHours(config: config),
              const SizedBox(height: 20),
              if (!SanctuaryLayout.mobile(context))
                const SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        'Before changing the schedule',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 16),
                      AppText(
                        'Add separate dates or a date range within the next 30 days. Select entire days, or choose multiple individual time slots.',
                      ),
                      SizedBox(height: 16),
                      AppText(
                        'Blocking prevents new confirmations. Existing confirmed bookings remain valid; cancel affected bookings separately if visits cannot take place.',
                      ),
                      SizedBox(height: 16),
                      AppText(
                        'Reopen a whole-day closure before reopening individual slots on that date. Capacity cannot be reduced below confirmed visitors and active holds.',
                      ),
                      SizedBox(height: 16),
                      AppText(
                        'Changes save in batches. If any fail, successful changes remain saved and you can retry only the failed changes.',
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
