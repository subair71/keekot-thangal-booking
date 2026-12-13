import 'package:keekot_thangal/app/router/mobile_destinations.dart';

import 'visit_date_picker.dart';
import '../../../core/widgets/adaptive_presentation.dart';

import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import 'slot_card.dart';
import 'mobile_visit_controls.dart';
import '../../../core/state/screen_value.dart';
import 'visit_form_state.dart';

class BookingPage extends ConsumerStatefulWidget {
  const BookingPage({super.key, this.calendar = false});
  final bool calendar;
  @override
  ConsumerState<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends ConsumerState<BookingPage> {
  final _visibleSlots = screenValue<(String, int)>(('', 12));
  final _continueKey = GlobalKey();
  final _continueFocus = FocusNode();

  VisitSelectionController get selection =>
      ref.read(visitSelectionProvider.notifier);

  @override
  void dispose() {
    _continueFocus.dispose();
    super.dispose();
  }

  void _selectSlot(String id) {
    selection.chooseSlot(id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ref.read(visitSelectionProvider).slotId != id) return;
      final buttonContext = _continueKey.currentContext;
      if (buttonContext == null) return;
      final button = buttonContext.widget as FilledButton;
      if (button.onPressed == null) return;
      // Keep keyboard and screen-reader users on their chosen slot.
      if (MediaQuery.accessibleNavigationOf(context) ||
          FocusManager.instance.highlightMode ==
              FocusHighlightMode.traditional) {
        return;
      }
      _continueFocus.requestFocus();
      Scrollable.ensureVisible(
        buttonContext,
        alignment: 0.5,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final (:day, :slotId, :visitors, :period) = ref.watch(
      visitSelectionProvider,
    );
    final date = day, selectedId = slotId, periodFilter = period;
    final requestedVisitors = visitors;
    final mobile = SanctuaryLayout.mobile(context);
    if (widget.calendar) {
      return const VisitCalendarPage();
    }
    return PageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeading(
            'Select your visit',
            eyebrow: mobile ? 'Step 1 of 2' : 'A time for quiet reflection',
            subtitle: mobile
                ? null
                : 'Choose a date, a time, and the number of visitors.',
          ),
          if (!mobile) ...[
            const BookingProgress(current: 0),
            const SizedBox(height: 24),
          ],
          AsyncPanel(
            value: ref.watch(configurationProvider),
            onRetry: () => ref.invalidate(configurationProvider),
            builder: (config) {
              final visitors = requestedVisitors.clamp(
                1,
                config.maxVisitorsPerBooking,
              );
              final dates = config.dates(),
                  closed =
                      ref.watch(closedDaysProvider).asData?.value ?? <String>{};
              if (!config.bookingEnabled || dates.isEmpty) {
                return const EmptyState(
                  title: 'Bookings are currently paused',
                  detail: 'Please check again soon.',
                );
              }
              final day = dates.contains(date)
                  ? date!
                  : dates.firstWhere(
                      (d) => !closed.contains(d),
                      orElse: () => dates.first,
                    );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    children: [
                      AppText(
                        mobile
                            ? DateFormat.yMMMM(
                                AppLanguage.of(context),
                              ).format(DateTime.parse(day))
                            : VisitClock.dayLabel(day),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final initial = dates.firstWhere(
                            (d) => !closed.contains(d),
                            orElse: () => dates.first,
                          );
                          if (closed.contains(initial)) {
                            showMessage(
                              context,
                              'No available dates in this booking window.',
                            );
                            return;
                          }
                          final picked = await pickMaqamDate(
                            context: context,
                            initialDate: DateTime.parse(
                              closed.contains(day) ? initial : day,
                            ),
                            firstDate: DateTime.parse(dates.first),
                            lastDate: DateTime.parse(dates.last),
                            selectableDayPredicate: (d) =>
                                !closed.contains(VisitClock.dayKey(d)),
                          );
                          if (picked != null && mounted) {
                            selection.chooseDate(VisitClock.dayKey(picked));
                          }
                        },
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: const AppText('Calendar'),
                      ),
                    ],
                  ),
                  if (mobile)
                    MobileVisitDays(
                      dates: dates,
                      day: day,
                      closed: closed,
                      onChanged: selection.chooseDate,
                    )
                  else
                    const SizedBox(height: 14),
                  if (!mobile)
                    SizedBox(
                      height:
                          (mobile ? 64 : 125) *
                          MediaQuery.textScalerOf(context).scale(1),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: dates.length,
                        separatorBuilder: (_, _) =>
                            SizedBox(width: mobile ? 7 : 12),
                        itemBuilder: (context, i) {
                          final d = dates[i],
                              dt = DateTime.parse(d),
                              selected = d == day;
                          return SizedBox(
                            width:
                                (mobile ? 59 : 82) *
                                MediaQuery.textScalerOf(context).scale(1),
                            child: Semantics(
                              selected: selected,
                              label: VisitClock.dayLabel(d),
                              child: OutlinedButton(
                                onPressed: closed.contains(d)
                                    ? null
                                    : () => selection.chooseDate(d),
                                style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    vertical: mobile ? 3 : 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  side: BorderSide(
                                    color: selected
                                        ? AppColors.gold
                                        : AppColors.outline,
                                    width: selected ? 2 : 1,
                                  ),
                                  backgroundColor: selected
                                      ? AppColors.emerald
                                      : SanctuaryLayout.mobile(context)
                                      ? AppColors.cream
                                      : AppColors.white,
                                  foregroundColor: selected
                                      ? AppColors.white
                                      : AppColors.emerald,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AppText(
                                      d == VisitClock.today()
                                          ? 'Today'
                                          : DateFormat('EEE', 'en').format(dt),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    AppText(
                                      '${dt.day}',
                                      style: TextStyle(
                                        fontFamily: mobile
                                            ? 'Newsreader'
                                            : 'Playfair Display',
                                        fontSize: mobile ? 19 : 34,
                                      ),
                                    ),
                                    if (!mobile || closed.contains(d))
                                      AppText(
                                        closed.contains(d)
                                            ? 'Closed'
                                            : DateFormat(
                                                'MMM',
                                                'en',
                                              ).format(dt),
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  if (!mobile) const SizedBox(height: 24),
                  if (!mobile)
                    const Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        StatusBadge('Available'),
                        StatusBadge('Full / past', neutral: true),
                        StatusBadge('Blocked', danger: true),
                      ],
                    ),
                  SizedBox(height: mobile ? 6 : 24),
                  AsyncPanel(
                    value: ref.watch(availabilityProvider(day)),
                    onRetry: () => ref.invalidate(availabilityProvider(day)),
                    builder: (availability) {
                      final selected = availability.slots
                          .where(
                            (s) => s.id == selectedId && s.accepts(visitors),
                          )
                          .firstOrNull;
                      if (availability.closed) {
                        return EmptyState(
                          title: 'No visits on this date',
                          detail: availability.reason,
                        );
                      }
                      if (mobile) {
                        final availableSlots = availability.slots
                            .where(
                              (slot) =>
                                  slot.accepts(visitors) &&
                                  switch (periodFilter) {
                                    'Morning' =>
                                      slot.startTime.compareTo('12:00') < 0,
                                    'Afternoon' =>
                                      slot.startTime.compareTo('12:00') >= 0 &&
                                          slot.startTime.compareTo('16:00') < 0,
                                    'Evening' =>
                                      slot.startTime.compareTo('16:00') >= 0,
                                    _ => true,
                                  },
                            )
                            .toList();
                        final group = '$day/$periodFilter';
                        final (shownGroup, limit) = ref.watch(_visibleSlots);
                        final count = shownGroup == group ? limit : 12;
                        final visible = availableSlots.take(count).toList();
                        if (selected != null &&
                            availableSlots.contains(selected) &&
                            !visible.contains(selected)) {
                          visible.add(selected);
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            MobileVisitorCount(
                              count: visitors,
                              maximum: config.maxVisitorsPerBooking,
                              onChanged: selection.chooseVisitors,
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 5,
                              children: [
                                for (final period in [
                                  'All times',
                                  'Morning',
                                  'Afternoon',
                                  'Evening',
                                ])
                                  ChoiceChip(
                                    label: AppText(
                                      period,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    labelPadding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    showCheckmark: false,
                                    selected: periodFilter == period,
                                    onSelected: (_) =>
                                        selection.choosePeriod(period),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            AppText(
                              VisitClock.dayLabel(day),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            if (availableSlots.isEmpty)
                              const EmptyState(
                                title: 'No visits on this date',
                                detail:
                                    'Choose another date to find an available time.',
                              )
                            else
                              LayoutBuilder(
                                builder: (context, c) {
                                  final scale =
                                      MediaQuery.textScalerOf(
                                        context,
                                      ).scale(14) /
                                      14;
                                  final cols = (c.maxWidth / (95 * scale))
                                      .floor()
                                      .clamp(1, 3);
                                  return Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      for (final slot in visible)
                                        SizedBox(
                                          width:
                                              (c.maxWidth - 6 * (cols - 1)) /
                                              cols,
                                          child: SlotCard(
                                            slot: slot,
                                            selected: selected?.id == slot.id,
                                            visitors: visitors,
                                            onSelect: () =>
                                                _selectSlot(slot.id),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            const SizedBox(height: 8),
                            FilledButton.icon(
                              key: _continueKey,
                              focusNode: _continueFocus,
                              onPressed: selected == null
                                  ? null
                                  : () {
                                      ref
                                          .read(draftProvider.notifier)
                                          .select(selected, visitors);
                                      openDestination(
                                        context,
                                        '/book/confirmation',
                                      );
                                    },
                              icon: const Icon(Icons.arrow_forward),
                              label: AppText(
                                selected == null
                                    ? 'Continue'
                                    : "${tr(context, 'Continue with')} ${VisitClock.timeLabel(selected.startTime)}",
                              ),
                            ),
                            if (count < availableSlots.length)
                              TextButton(
                                onPressed: () => ref
                                    .read(_visibleSlots.notifier)
                                    .set((group, count + 12)),
                                child: const AppText('Show more times'),
                              ),
                          ],
                        );
                      }
                      final openSlots = availability.slots
                          .where((s) => s.accepts(visitors))
                          .toList();
                      final main = Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SurfaceCard(
                            color: AppColors.mint,
                            padding: 18,
                            child: InfoLine(
                              Icons.spa_outlined,
                              'A peaceful visit for everyone',
                              'Please arrive ${config.arrivalMinutes} minutes early and keep your pass ready.',
                            ),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final label in [
                                'All times',
                                'Morning',
                                'Afternoon',
                                'Evening',
                              ])
                                ChoiceChip(
                                  label: AppText(label),
                                  selected: periodFilter == label,
                                  onSelected: (_) =>
                                      selection.choosePeriod(label),
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          if (openSlots.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 20),
                              child: AppText(
                                'No available time for this group. Try another date or adjust the number of visitors.',
                              ),
                            ),
                          if (periodFilter != 'All times' &&
                              !openSlots.any(
                                (s) => periodFilter == 'Morning'
                                    ? s.startTime.compareTo('12:00') < 0
                                    : periodFilter == 'Afternoon'
                                    ? s.startTime.compareTo('12:00') >= 0 &&
                                          s.startTime.compareTo('16:00') < 0
                                    : s.startTime.compareTo('16:00') >= 0,
                              ))
                            const Padding(
                              padding: EdgeInsets.only(bottom: 20),
                              child: AppText(
                                'No scheduled slots in this period. Choose All times or another date.',
                              ),
                            ),
                          for (final period in [
                            ('Morning', '00:00', '12:00'),
                            ('Afternoon', '12:00', '16:00'),
                            ('Evening', '16:00', '24:00'),
                          ]) ...[
                            if ((periodFilter == 'All times' ||
                                    periodFilter == period.$1) &&
                                openSlots.any(
                                  (s) =>
                                      s.startTime.compareTo(period.$2) >= 0 &&
                                      s.startTime.compareTo(period.$3) < 0,
                                )) ...[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: AppText(
                                  period.$1,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final slots = openSlots
                                      .where(
                                        (s) =>
                                            s.startTime.compareTo(period.$2) >=
                                                0 &&
                                            s.startTime.compareTo(period.$3) <
                                                0,
                                      )
                                      .toList();
                                  final scaledWidth =
                                      210 *
                                      MediaQuery.textScalerOf(context).scale(1);
                                  final cols = SanctuaryLayout.mobile(context)
                                      ? (MediaQuery.textScalerOf(
                                                  context,
                                                ).scale(1) >
                                                1.3
                                            ? (MediaQuery.textScalerOf(
                                                        context,
                                                      ).scale(1) >
                                                      1.8
                                                  ? 1
                                                  : 2)
                                            : 3)
                                      : ((constraints.maxWidth + 8) /
                                                (scaledWidth + 8))
                                            .floor()
                                            .clamp(1, 3);
                                  return Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final slot in slots)
                                        SizedBox(
                                          width:
                                              (constraints.maxWidth -
                                                  8 * (cols - 1)) /
                                              cols,
                                          child: SlotCard(
                                            slot: slot,
                                            selected: selected?.id == slot.id,
                                            visitors: visitors,
                                            onSelect: () =>
                                                _selectSlot(slot.id),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 26),
                            ],
                          ],
                        ],
                      );
                      return TwoColumn(
                        asideFirstOnMobile: true,
                        main: main,
                        aside: SurfaceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppText(
                                'Your visit',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              if (!SanctuaryLayout.mobile(context)) ...[
                                const SizedBox(height: 24),
                                InfoLine(
                                  Icons.schedule,
                                  'Visiting hours',
                                  config.hoursForDate(day),
                                ),
                                const SizedBox(height: 22),
                                InfoLine(
                                  Icons.hourglass_empty,
                                  'Duration',
                                  '${config.slotDurationMinutes} minutes · India time',
                                ),
                                const SizedBox(height: 24),
                                const Divider(),
                                const SizedBox(height: 16),
                              ] else ...[
                                const SizedBox(height: 12),
                                AppText(
                                  '${config.hoursForDate(day)} · ${tr(context, '${config.slotDurationMinutes} minutes · India time')}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                const Divider(height: 28),
                              ],
                              const AppText(
                                'Number of visitors',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  IconButton.filledTonal(
                                    tooltip: tr(context, 'Remove one visitor'),
                                    onPressed: visitors <= 1
                                        ? null
                                        : () => selection.chooseVisitors(
                                            visitors - 1,
                                          ),
                                    icon: const Icon(Icons.remove),
                                  ),
                                  Expanded(
                                    child: AppText(
                                      '$visitors',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                  ),
                                  IconButton.filled(
                                    tooltip: tr(context, 'Add one visitor'),
                                    onPressed:
                                        visitors >=
                                                config.maxVisitorsPerBooking ||
                                            (selected != null &&
                                                visitors >= selected.remaining)
                                        ? null
                                        : () => selection.chooseVisitors(
                                            visitors + 1,
                                          ),
                                    icon: const Icon(Icons.add),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              AppText(
                                'Up to ${config.maxVisitorsPerBooking} visitors per booking.',
                              ),
                              const SizedBox(height: 24),
                              Semantics(
                                liveRegion: true,
                                child: AppText(
                                  selected == null
                                      ? (selectedId == null
                                            ? 'Select an available time to continue.'
                                            : 'Your selected time is no longer available for this group. Choose another time.')
                                      : '${VisitClock.dayLabel(day)}\n${selected.label}',
                                  style: const TextStyle(
                                    color: AppColors.emerald,
                                    height: 1.7,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              FilledButton.icon(
                                key: _continueKey,
                                focusNode: _continueFocus,
                                onPressed: selected == null
                                    ? null
                                    : () {
                                        ref
                                            .read(draftProvider.notifier)
                                            .select(selected, visitors);
                                        openDestination(
                                          context,
                                          '/book/confirmation',
                                        );
                                      },
                                icon: const Icon(Icons.check_circle_outline),
                                label: const AppText('Continue'),
                              ),
                              const SizedBox(height: 14),
                              const AppText(
                                'After mobile verification, your places are held for 5 minutes while you confirm.',
                                style: TextStyle(fontSize: 13, height: 1.6),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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
