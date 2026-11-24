import 'dart:math' as math;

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

/// The home sheet supplies bounded height so only availability scrolls.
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
            : availability.slots.where((slot) => slot.accepts(count)).toList();
        final selected = slots
            .where(
              (slot) =>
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

        return _BookingLayout(
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DateButton(
                day: day,
                dates: dates,
                open: open,
                onChanged: controller.date,
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  const AppText(
                    'Available Time Slots',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  if (availability != null)
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 7, color: AppColors.available),
                        SizedBox(width: 4),
                        AppText(
                          'Live',
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.4,
                            color: AppColors.available,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 4),
              AppText(
                '${config.slotDurationMinutes} ${tr(context, 'Mins')} · ${config.hoursForDate(day)}',
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
          bodyBuilder: (scrollable) => current.when(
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
              return scrollable
                  ? SingleChildScrollView(child: message)
                  : message;
            },
            data: (value) => _SlotGrid(
              scrollable: scrollable,
              day: day,
              slots: slots,
              selected: selected,
              invalidSelection: invalidSelection,
              closed: value.closed,
              reason: value.reason,
              onSelected: (slot) => controller.slot(day, slot.id),
            ),
          ),
          footer: _BookingFooter(
            day: day,
            count: count,
            maximum: config.maxVisitorsPerBooking,
            selected: selected,
            onCountChanged: controller.visitors,
            onContinue: selected == null
                ? null
                : () {
                    ref.read(draftProvider.notifier).select(selected, count);
                    if (onContinue != null) {
                      onContinue!();
                    } else {
                      context.go('/book/confirmation');
                    }
                  },
          ),
        );
      },
    );
    return closedDays.isLoading || closedDays.hasError
        ? SingleChildScrollView(child: panel)
        : panel;
  }
}

class _BookingLayout extends StatelessWidget {
  const _BookingLayout({
    required this.header,
    required this.bodyBuilder,
    required this.footer,
  });
  final Widget header, footer;
  final Widget Function(bool scrollable) bodyBuilder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Keep a usable slot region when text is enlarged. Short viewports scroll
      // the complete form so the footer can never be pushed out of reach.
      final minimumHeight = math.max(
        320.0,
        MediaQuery.textScalerOf(context).scale(14) * 18,
      );
      final scrollAll = constraints.maxHeight < minimumHeight;
      final body = bodyBuilder(!scrollAll);
      final content = Column(
        mainAxisSize: scrollAll ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          if (scrollAll) body else Expanded(child: body),
          footer,
        ],
      );
      return scrollAll
          ? SingleChildScrollView(
              key: const ValueKey('mobile-booking-scroll'),
              child: content,
            )
          : content;
    },
  );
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
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined, size: 18),
            const SizedBox(width: 9),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 2,
                children: [
                  AppText(
                    DateFormat(
                      'EEE, d MMM yyyy',
                      AppLanguage.of(context),
                    ).format(DateTime.parse(day)),
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (day == VisitClock.today())
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.mint,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const AppText(
                        'Today',
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.4,
                          color: AppColors.secondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.expand_more, size: 20),
          ],
        ),
      ),
    ),
  );
}

const _timeStyle = TextStyle(
  fontFamily: 'Plus Jakarta Sans',
  fontSize: 14,
  height: 1.25,
  fontWeight: FontWeight.w600,
);

class _SlotGrid extends StatefulWidget {
  const _SlotGrid({
    required this.scrollable,
    required this.day,
    required this.slots,
    required this.selected,
    required this.invalidSelection,
    required this.closed,
    required this.reason,
    required this.onSelected,
  });
  final String day, reason;
  final List<VisitSlot> slots;
  final VisitSlot? selected;
  final bool invalidSelection, closed, scrollable;
  final ValueChanged<VisitSlot> onSelected;

  @override
  State<_SlotGrid> createState() => _SlotGridState();
}

class _SlotGridState extends State<_SlotGrid> {
  // Keep only text dimensions. Capacity, selection and eligibility are live.
  final _labelSizes = <String, Size>{};
  TextScaler? _scaler;

  @override
  void initState() {
    super.initState();
    PaintingBinding.instance.systemFonts.addListener(_fontsChanged);
  }

  void _fontsChanged() => setState(_labelSizes.clear);

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_fontsChanged);
    super.dispose();
  }

  Size _largestLabel(TextScaler scaler) {
    if (_scaler != scaler) {
      _labelSizes.clear();
      _scaler = scaler;
    }
    TextPainter? painter;
    double width = 0, height = 0;
    for (final slot in widget.slots) {
      var size = _labelSizes[slot.startTime];
      if (size == null) {
        final measure = painter ??= TextPainter(
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        );
        measure.text = TextSpan(
          text: VisitClock.timeLabel(slot.startTime),
          style: _timeStyle,
        );
        measure.layout();
        size = _labelSizes[slot.startTime] = measure.size;
      }
      width = math.max(width, size.width);
      height = math.max(height, size.height);
    }
    painter?.dispose();
    return Size(width, height);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scaler = MediaQuery.textScalerOf(context);
      final label = _largestLabel(scaler);
      final minimumWidth = label.width + 36;
      var columns =
          scaler.scale(14) <= 17.5 &&
              constraints.maxWidth >= minimumWidth * 3 + 16
          ? 3
          : 2;
      if (constraints.maxWidth < minimumWidth * 2 + 8) columns = 1;
      final rowHeight = math.max(44.0, label.height + 20);

      return CustomScrollView(
        key: ValueKey('mobile-slots-${widget.day}'),
        primary: widget.scrollable,
        shrinkWrap: !widget.scrollable,
        physics: widget.scrollable
            ? null
            : const NeverScrollableScrollPhysics(),
        slivers: [
          if (widget.invalidSelection)
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 10),
              sliver: SliverToBoxAdapter(
                child: Semantics(
                  liveRegion: true,
                  child: const AppText(
                    'Your selected time is no longer available for this group. Choose another time.',
                    style: TextStyle(fontSize: 12, color: AppColors.error),
                  ),
                ),
              ),
            ),
          if (widget.closed || widget.slots.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      widget.closed
                          ? 'No visits on this date'
                          : 'Choose another date to find an available time.',
                    ),
                    if (widget.closed && widget.reason.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      AppText(widget.reason),
                    ],
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 8),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 6,
                  mainAxisExtent: rowHeight,
                ),
                itemCount: widget.slots.length,
                itemBuilder: (context, index) => _Slot(
                  slot: widget.slots[index],
                  selected: widget.selected?.id == widget.slots[index].id,
                  onTap: () => widget.onSelected(widget.slots[index]),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _BookingFooter extends StatelessWidget {
  const _BookingFooter({
    required this.day,
    required this.count,
    required this.maximum,
    required this.selected,
    required this.onCountChanged,
    required this.onContinue,
  });
  final String day;
  final int count, maximum;
  final VisitSlot? selected;
  final ValueChanged<int> onCountChanged;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('mobile-booking-footer'),
    padding: const EdgeInsets.only(top: 8, bottom: 6),
    decoration: const BoxDecoration(
      color: AppColors.ivory,
      border: Border(top: BorderSide(color: AppColors.outline)),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            MediaQuery.textScalerOf(context).scale(14) > 18.2 ||
            constraints.maxWidth < 320;
        final stepper = Container(
          decoration: BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: tr(context, 'Remove one visitor'),
                constraints: const BoxConstraints.tightFor(
                  width: 44,
                  height: 44,
                ),
                onPressed: count <= 1 ? null : () => onCountChanged(count - 1),
                icon: const Icon(Icons.remove, size: 18),
              ),
              Semantics(
                liveRegion: true,
                label: tr(context, '$count visitors'),
                excludeSemantics: true,
                child: SizedBox(
                  width: math.max(
                    30.0,
                    MediaQuery.textScalerOf(context).scale(24),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: tr(context, 'Add one visitor'),
                constraints: const BoxConstraints.tightFor(
                  width: 44,
                  height: 44,
                ),
                onPressed: count >= maximum
                    ? null
                    : () => onCountChanged(count + 1),
                icon: const Icon(Icons.add, size: 18),
              ),
            ],
          ),
        );
        final proceed = FilledButton.icon(
          key: const ValueKey('quick-continue'),
          onPressed: onContinue,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          iconAlignment: IconAlignment.end,
          icon: const Icon(Icons.arrow_forward, size: 18),
          label: const AppText(
            'Continue',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.4),
          ),
        );
        const label = AppText(
          'Visitors',
          style: TextStyle(fontSize: 11, height: 1.4, color: AppColors.muted),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (stacked) ...[
              Row(
                children: [
                  const Expanded(child: label),
                  stepper,
                ],
              ),
              const SizedBox(height: 8),
              proceed,
            ] else
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [label, const SizedBox(height: 2), stepper],
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: proceed),
                ],
              ),
            const SizedBox(height: 4),
            Wrap(
              alignment: selected == null
                  ? WrapAlignment.center
                  : WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 2,
              children: [
                if (selected != null)
                  Semantics(
                    liveRegion: true,
                    child: AppText(
                      "${DateFormat('d MMM', AppLanguage.of(context)).format(DateTime.parse(day))} · ${VisitClock.timeLabel(selected!.startTime)}",
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                const AppText(
                  '100% Free Booking',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.slot,
    required this.selected,
    required this.onTap,
  });
  final VisitSlot slot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${slot.label}, ${tr(context, '${slot.remaining} places left')}',
    button: true,
    enabled: true,
    selected: selected,
    onTap: onTap,
    excludeSemantics: true,
    child: OutlinedButton(
      key: ValueKey('mobile-slot-${slot.id}'),
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        backgroundColor: selected ? AppColors.emerald : AppColors.white,
        foregroundColor: selected ? AppColors.white : AppColors.primary,
        side: BorderSide(
          color: selected ? AppColors.emerald : AppColors.outline,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            VisitClock.timeLabel(slot.startTime),
            style: _timeStyle,
            softWrap: false,
          ),
          if (selected) ...[
            const SizedBox(width: 4),
            const Icon(Icons.check, size: 12),
          ],
        ],
      ),
    ),
  );
}
