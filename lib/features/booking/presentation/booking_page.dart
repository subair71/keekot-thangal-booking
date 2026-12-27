import 'visit_date_picker.dart';
import '../../../core/widgets/adaptive_presentation.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../domain/booking_models.dart';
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

  void _continue(VisitSlot slot, int visitors) {
    AppHaptics.confirm();
    ref.read(draftProvider.notifier).select(slot, visitors);
    context.go('/book/confirmation');
  }

  /// The slot that Continue would book, resolved the same way as the slot
  /// list so the sticky mobile bar and the list always agree.
  ({String day, VisitSlot? slot, int visitors})? _currentChoice() {
    final config = ref.watch(configurationProvider).asData?.value;
    if (config == null) return null;
    final dates = config.dates();
    if (!config.bookingEnabled || dates.isEmpty) return null;
    final (:day, :slotId, :visitors, period: _) = ref.watch(
      visitSelectionProvider,
    );
    final closed = ref.watch(closedDaysProvider).asData?.value ?? <String>{};
    final resolvedDay = dates.contains(day)
        ? day!
        : dates.firstWhere(
            (d) => !closed.contains(d),
            orElse: () => dates.first,
          );
    final count = visitors.clamp(1, config.maxVisitorsPerBooking);
    final availability = ref
        .watch(availabilityProvider(resolvedDay))
        .asData
        ?.value;
    final slot = availability == null || availability.closed
        ? null
        : availability.slots
              .where((s) => s.id == slotId && s.accepts(count))
              .firstOrNull;
    return (day: resolvedDay, slot: slot, visitors: count);
  }

  Future<void> _confirmLeave() async {
    final router = GoRouter.of(context);
    final discard = await confirmDialog(
      context,
      'Discard this booking?',
      'Your selected time is not reserved yet.',
      confirmLabel: 'Discard',
    );
    if (!discard || !mounted) return;
    selection.clear();
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.calendar) {
      return const VisitCalendarPage();
    }
    final slotId = ref.watch(visitSelectionProvider.select((s) => s.slotId));
    final mobile = SanctuaryLayout.mobile(context);
    final page = PopScope<Object?>(
      // Ask before dropping a chosen time with the system back gesture.
      canPop: slotId == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: _buildPage(context),
    );
    if (!mobile) return page;
    return Column(
      children: [
        Expanded(child: page),
        _MobileContinueBar(
          choice: _currentChoice(),
          buttonKey: _continueKey,
          focusNode: _continueFocus,
          onContinue: _continue,
        ),
      ],
    );
  }

  Widget _buildPage(BuildContext context) {
    final (:day, :slotId, :visitors, :period) = ref.watch(
      visitSelectionProvider,
    );
    final date = day, selectedId = slotId, periodFilter = period;
    final requestedVisitors = visitors;
    final mobile = SanctuaryLayout.mobile(context);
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
                          if (mobile) {
                            await context.push<void>('/book?view=calendar');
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
                                    borderRadius: BorderRadius.circular(
                                      SanctuaryRadius.md,
                                    ),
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
                                            ? AppFonts.serif
                                            : AppFonts.display,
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
                        // Phones list every open time under Morning /
                        // Afternoon / Evening headings instead of small
                        // filter chips.
                        final availableSlots = availability.slots
                            .where((slot) => slot.accepts(visitors))
                            .toList();
                        final group = day;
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
                                  final width =
                                      (c.maxWidth - 6 * (cols - 1)) / cols;
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (final (label, from, to) in [
                                        ('Morning', '00:00', '12:00'),
                                        ('Afternoon', '12:00', '16:00'),
                                        ('Evening', '16:00', '24:00'),
                                      ])
                                        if (visible.any(
                                          (s) =>
                                              s.startTime.compareTo(from) >=
                                                  0 &&
                                              s.startTime.compareTo(to) < 0,
                                        )) ...[
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 6,
                                              bottom: 6,
                                            ),
                                            child: AppText(
                                              label,
                                              style: Theme.of(
                                                context,
                                              ).textTheme.titleSmall,
                                            ),
                                          ),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: [
                                              for (final slot in visible.where(
                                                (s) =>
                                                    s.startTime.compareTo(
                                                          from,
                                                        ) >=
                                                        0 &&
                                                    s.startTime.compareTo(to) <
                                                        0,
                                              ))
                                                SizedBox(
                                                  width: width,
                                                  child: SlotCard(
                                                    slot: slot,
                                                    selected:
                                                        selected?.id == slot.id,
                                                    visitors: visitors,
                                                    onSelect: () =>
                                                        _selectSlot(slot.id),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                    ],
                                  );
                                },
                              ),
                            const SizedBox(height: 8),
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
                                    : () => _continue(selected, visitors),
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

/// Keeps the visit summary and Continue in reach at the bottom of the phone
/// screen while the slot list scrolls.
class _MobileContinueBar extends StatelessWidget {
  const _MobileContinueBar({
    required this.choice,
    required this.buttonKey,
    required this.focusNode,
    required this.onContinue,
  });
  final ({String day, VisitSlot? slot, int visitors})? choice;
  final Key buttonKey;
  final FocusNode focusNode;
  final void Function(VisitSlot slot, int visitors) onContinue;

  @override
  Widget build(BuildContext context) {
    final choice = this.choice;
    if (choice == null) return const SizedBox.shrink();
    final slot = choice.slot;
    final summary = slot == null
        ? 'Select an available time to continue.'
        : '${VisitClock.dayLabel(choice.day)} · '
              '${VisitClock.timeLabel(slot.startTime)}';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SanctuaryPalette.surface,
        border: const Border(top: BorderSide(color: SanctuaryPalette.outline)),
        boxShadow: [
          BoxShadow(
            color: SanctuaryPalette.primary.withValues(alpha: .05),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SanctuaryLayout.pageMargin,
            SanctuarySpacing.sm,
            SanctuaryLayout.pageMargin,
            SanctuarySpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                liveRegion: true,
                child: Row(
                  children: [
                    Expanded(
                      child: AppText(
                        summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: SanctuaryPalette.muted,
                        ),
                      ),
                    ),
                    if (slot != null) ...[
                      const SizedBox(width: SanctuarySpacing.sm),
                      const Icon(
                        Icons.people_outline,
                        size: 18,
                        color: SanctuaryPalette.primary,
                      ),
                      const SizedBox(width: SanctuarySpacing.xs),
                      Text(
                        '${choice.visitors}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: SanctuarySpacing.sm),
              FilledButton.icon(
                key: buttonKey,
                focusNode: focusNode,
                onPressed: slot == null
                    ? null
                    : () => onContinue(slot, choice.visitors),
                icon: const Icon(Icons.arrow_forward),
                label: AppText(
                  slot == null
                      ? 'Continue'
                      : "${tr(context, 'Continue with')} "
                            '${VisitClock.timeLabel(slot.startTime)}',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
