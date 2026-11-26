import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import '../../../core/localization/app_language.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../../../core/widgets/mobile_reference.dart';
import '../../booking/domain/booking_models.dart';

class AdminDateHours extends ConsumerStatefulWidget {
  const AdminDateHours({
    super.key,
    required this.config,
    this.standalone = false,
  });
  final bool standalone;
  final BookingConfiguration config;
  @override
  ConsumerState<AdminDateHours> createState() => _AdminDateHoursState();
}

class _AdminDateHoursState extends ConsumerState<AdminDateHours> {
  final _dayProvider = screenValue<String>(VisitClock.today());
  final _openingOverrideProvider =
      screenValue<({String hours, TimeOfDay time})?>(null);
  final _closingOverrideProvider =
      screenValue<({String hours, TimeOfDay time})?>(null);
  TimeOfDay get start => effectiveTime(true);
  TimeOfDay get end => effectiveTime(false);

  TimeOfDay effectiveTime(bool opening) {
    final day = ref.read(_dayProvider);
    final edit = ref.read(
      opening ? _openingOverrideProvider : _closingOverrideProvider,
    );
    if (edit != null && edit.hours == widget.config.hoursForDate(day)) {
      return edit.time;
    }
    return savedTime(opening);
  }

  final _busyProvider = screenValue<bool>(false);
  final _messageProvider = screenValue<String?>(null);
  TimeOfDay savedTime(bool opening) {
    final saved = widget.config.dateHours[ref.read(_dayProvider)] as Map?;
    TimeOfDay parse(String value) {
      final parts = value.split(':');
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }

    return parse(
      opening
          ? (saved?['openingTime'] as String? ?? widget.config.openingTime)
          : (saved?['closingTime'] as String? ?? widget.config.closingTime),
    );
  }

  String value(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  Future<void> pickTime(bool opening) async {
    final picked = await pickMaqamTime(
      context: context,
      initialTime: opening ? start : end,
    );
    if (picked != null && mounted) {
      final provider = opening
          ? _openingOverrideProvider
          : _closingOverrideProvider;
      ref.read(provider.notifier).set((
        hours: widget.config.hoursForDate(ref.read(_dayProvider)),
        time: picked,
      ));
    }
  }

  Future<void> save(bool reset) async {
    final duration =
        end.hour * 60 + end.minute - start.hour * 60 - start.minute;
    if (!reset &&
        (duration <= 0 || duration % widget.config.slotDurationMinutes != 0)) {
      ref
          .read(_messageProvider.notifier)
          .set(
            'End time must be after start time and hours must contain complete ${widget.config.slotDurationMinutes}-minute slots.',
          );
      return;
    }

    ref.read(_busyProvider.notifier).set(true);
    ref.read(_messageProvider.notifier).set(null);

    final day = ref.read(_dayProvider);
    try {
      await ref.read(adminRepositoryProvider).setDateHours({
        'visitDate': day,
        'openingTime': value(start),
        'closingTime': value(end),
        'reset': reset,
      });
      if (!mounted) return;
      ref.invalidate(availabilityProvider(day));
      ref.invalidate(configurationProvider);
      ref.invalidate(adminDashboardProvider);
      if (mounted) {
        ref
            .read(_messageProvider.notifier)
            .set(
              reset
                  ? 'Default hours restored for ${VisitClock.dayLabel(day)}.'
                  : 'Hours saved for ${VisitClock.dayLabel(day)}.',
            );
      }
    } catch (e) {
      if (mounted) ref.read(_messageProvider.notifier).set(failureMessage(e));
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = ref.watch(_dayProvider);
    ref.watch(_openingOverrideProvider);
    ref.watch(_closingOverrideProvider);
    final busy = ref.watch(_busyProvider);
    final message = ref.watch(_messageProvider);

    final hours = widget.config.dateHours[day] as Map?;
    final minutes =
        (end.hour * 60 + end.minute) - (start.hour * 60 + start.minute);
    final complete =
        minutes > 0 && minutes % widget.config.slotDurationMinutes == 0;
    final mobile = widget.standalone && SanctuaryLayout.mobile(context);
    Widget timeField(bool opening) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MobileFieldLabel(opening ? 'Start' : 'End'),
        OutlinedButton(
          onPressed: busy ? null : () => pickTime(opening),
          child: Text(VisitClock.timeLabel(value(opening ? start : end))),
        ),
      ],
    );
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.standalone) ...[
          AppText(
            'Hours for a specific date',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          const AppText(
            'Choose a date, then set its visiting hours. For example: Wednesday, 8:00 AM–5:00 PM. Other dates keep their default hours.',
          ),
          const SizedBox(height: 12),
        ],
        if (mobile) const MobileFieldLabel('Visit date'),
        OutlinedButton.icon(
          icon: const Icon(Icons.calendar_today),
          label: AppText(VisitClock.dayLabel(day)),
          onPressed: busy
              ? null
              : () async {
                  final today = DateTime.parse(VisitClock.today());
                  final picked = await pickMaqamDate(
                    context: context,
                    initialDate: DateTime.parse(day),
                    firstDate: today,
                    lastDate: today.add(const Duration(days: 30)),
                  );
                  if (picked != null && mounted) {
                    ref
                        .read(_dayProvider.notifier)
                        .set(VisitClock.dayKey(picked));
                    ref.read(_messageProvider.notifier).set(null);
                    ref.read(_openingOverrideProvider.notifier).set(null);
                    ref.read(_closingOverrideProvider.notifier).set(null);
                  }
                },
        ),
        if (mobile) ...[
          const SizedBox(height: 10),
          MobileCallout(
            'Default hours',
            '${widget.config.hours} · ${widget.config.slotDurationMinutes} ${tr(context, 'Mins')}',
            icon: Icons.access_time,
          ),
        ] else
          AppText(
            hours == null
                ? 'Current hours: ${widget.config.hours} (default)'
                : 'Current hours: ${VisitClock.timeLabel(hours['openingTime'] as String)} – ${VisitClock.timeLabel(hours['closingTime'] as String)}',
          ),
        const SizedBox(height: 12),
        if (mobile)
          LayoutBuilder(
            builder: (context, c) =>
                c.maxWidth < MediaQuery.textScalerOf(context).scale(220)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      timeField(true),
                      const SizedBox(height: 8),
                      timeField(false),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: timeField(true)),
                      const SizedBox(width: 8),
                      Expanded(child: timeField(false)),
                    ],
                  ),
          )
        else
          OutlinedButton(
            onPressed: busy ? null : () => pickTime(true),
            child: AppText('Start: ${VisitClock.timeLabel(value(start))}'),
          ),
        if (!mobile)
          OutlinedButton(
            onPressed: busy ? null : () => pickTime(false),
            child: AppText('End: ${VisitClock.timeLabel(value(end))}'),
          ),
        const SizedBox(height: 12),
        if (mobile)
          Semantics(
            liveRegion: true,
            child: MobileCallout(
              'Complete slots required',
              complete
                  ? "${minutes ~/ widget.config.slotDurationMinutes} ${tr(context, 'slots')} · ${widget.config.slotDurationMinutes} ${tr(context, 'Mins')}"
                  : 'Choose an end time after the start time with complete ${widget.config.slotDurationMinutes}-minute slots.',
              warning: !complete,
              icon: Icons.schedule,
            ),
          )
        else
          SurfaceCard(
            color: complete ? AppColors.mint : AppColors.rose,
            padding: 16,
            child: Semantics(
              liveRegion: true,
              child: AppText(
                complete
                    ? 'Proposed hours: ${VisitClock.timeLabel(value(start))} – ${VisitClock.timeLabel(value(end))} · ${minutes ~/ widget.config.slotDurationMinutes} complete slots, ${widget.config.slotDurationMinutes} minutes each. Availability still depends on closures and capacity.'
                    : 'Choose an end time after the start time with complete ${widget.config.slotDurationMinutes}-minute slots.',
              ),
            ),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy || !complete ? null : () => save(false),
          child: AppText(busy ? 'Saving…' : 'Save date hours'),
        ),
        TextButton(
          onPressed: busy || hours == null ? null : () => save(true),
          child: const AppText('Restore default hours'),
        ),
        if (!mobile)
          const AppText(
            'Whole-day closures and blocked slots still apply. Changes affecting confirmed visitors or active holds cannot be saved.',
          ),
        if (message != null) ...[
          const SizedBox(height: 12),
          Semantics(liveRegion: true, child: AppText(message)),
        ],
      ],
    );
    return mobile ? fields : SurfaceCard(child: fields);
  }
}
