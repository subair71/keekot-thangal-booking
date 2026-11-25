import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import '../../../core/localization/app_language.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../data/booking_export.dart' deferred as booking_export;
import '../data/export_download.dart';

class AdminExportButton extends ConsumerStatefulWidget {
  const AdminExportButton({super.key, this.fullPage = false});
  final bool fullPage;
  @override
  ConsumerState<AdminExportButton> createState() => _AdminExportButtonState();
}

class _AdminExportButtonState extends ConsumerState<AdminExportButton> {
  final _format = screenValue('pdf');
  final _busyProvider = screenValue<bool>(false);
  final _selectedDateProvider = screenValue<DateTime>(
    DateTime.parse(VisitClock.today()),
  );
  final _allDayProvider = screenValue<bool>(true);
  final _startProvider = screenValue<TimeOfDay>(
    const TimeOfDay(hour: 7, minute: 0),
  );
  final _endProvider = screenValue<TimeOfDay>(
    const TimeOfDay(hour: 19, minute: 0),
  );

  int minutes(TimeOfDay value) => value.hour * 60 + value.minute;
  String timeLabel(TimeOfDay value) => VisitClock.timeLabel(
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}',
  );

  Future<void> pickDate() async {
    final value = await pickMaqamDate(
      context: context,
      initialDate: ref.read(_selectedDateProvider),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100, 12, 31),
    );
    if (value != null && mounted) {
      ref.read(_selectedDateProvider.notifier).set(value);
    }
  }

  Future<void> pickTime(bool isStart) async {
    final value = await pickMaqamTime(
      context: context,
      initialTime: isStart ? ref.read(_startProvider) : ref.read(_endProvider),
    );
    if (value != null && mounted) {
      if (isStart) {
        ref.read(_startProvider.notifier).set(value);
      } else {
        ref.read(_endProvider.notifier).set(value);
      }
    }
  }

  Future<void> download(String format) async {
    if (ref.read(_busyProvider) ||
        ref.read(authProvider).asData?.value?.admin != true) {
      return;
    }
    final day = VisitClock.dayKey(ref.read(_selectedDateProvider));
    final from = ref.read(_allDayProvider)
        ? 0
        : minutes(ref.read(_startProvider));
    final until = ref.read(_allDayProvider)
        ? 1440
        : minutes(ref.read(_endProvider));
    if (from >= until) {
      showMessage(context, 'End time must be after start time.');
      return;
    }
    ref.read(_busyProvider.notifier).set(true);
    try {
      final bookings = await ref
          .read(adminRepositoryProvider)
          .exportBookingsForDate(day)
          .timeout(const Duration(seconds: 30));
      await booking_export.loadLibrary();
      final bytes = format == 'xlsx'
          ? booking_export.BookingExport.excel(
              day,
              bookings,
              startMinute: from,
              endMinute: until,
            )
          : await booking_export.BookingExport.pdf(
              day,
              bookings,
              startMinute: from,
              endMinute: until,
            );
      if (!mounted) return;
      await downloadExport(
        bytes,
        'keekkott-bookings-$day-${booking_export.BookingExport.filePeriod(from, until)}.$format',
        format == 'xlsx'
            ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
            : 'application/pdf',
      );
      if (mounted) {
        showMessage(context, 'Report prepared for $day (India time).');
      }
    } on TimeoutException {
      if (mounted) {
        showMessage(
          context,
          'The report took too long to load. Please try again.',
        );
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, failureMessage(e));
      }
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(_busyProvider);
    final selectedDate = ref.watch(_selectedDateProvider);
    final allDay = ref.watch(_allDayProvider);
    final start = ref.watch(_startProvider);
    final end = ref.watch(_endProvider);
    if (widget.fullPage) {
      final format = ref.watch(_format);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: PageHeading('Export bookings', eyebrow: 'Data export'),
              ),
              IconButton(
                tooltip: tr(context, 'Close'),
                icon: const Icon(Icons.close),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/admin/bookings');
                  }
                },
              ),
            ],
          ),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppText('Visit date'),
                OutlinedButton.icon(
                  onPressed: busy ? null : pickDate,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: AppText(
                    VisitClock.dayLabel(VisitClock.dayKey(selectedDate)),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const AppText('All day'),
                  value: allDay,
                  onChanged: busy
                      ? null
                      : (v) => ref.read(_allDayProvider.notifier).set(v),
                ),
                if (!allDay) ...[
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => pickTime(true),
                    icon: const Icon(Icons.schedule),
                    label: AppText('Start: ${timeLabel(start)}'),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => pickTime(false),
                    icon: const Icon(Icons.schedule),
                    label: AppText('End: ${timeLabel(end)}'),
                  ),
                  if (minutes(start) >= minutes(end))
                    const AppText('End time must be after start time.'),
                ],
                const SizedBox(height: 12),
                const AppText('File format'),
                const SizedBox(height: 4),
                MaqamSegments<String>(
                  children: {
                    'pdf': AppText('PDF document'),
                    'xlsx': AppText('Excel workbook'),
                  },
                  value: format,
                  onChanged: (v) {
                    if (!busy) ref.read(_format.notifier).set(v);
                  },
                ),
                const SizedBox(height: 12),
                SurfaceCard(
                  padding: 10,
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: .06),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppText('Selected period'),
                      Text(
                        '${VisitClock.dayLabel(VisitClock.dayKey(selectedDate))} · ${allDay ? tr(context, 'All day') : "${timeLabel(start)} – ${timeLabel(end)}"}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: busy || (!allDay && minutes(start) >= minutes(end))
                      ? null
                      : () => download(format),
                  icon: const Icon(Icons.download_outlined),
                  label: AppText(
                    busy
                        ? 'Preparing report…'
                        : format == 'pdf'
                        ? 'Download PDF'
                        : 'Download Excel',
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return SurfaceCard(
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            'Download bookings',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const AppText(
            'Select a visit date and time frame. All times are India Standard Time (IST).',
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy ? null : pickDate,
            icon: const Icon(Icons.calendar_month_outlined),
            label: AppText(
              VisitClock.dayLabel(VisitClock.dayKey(selectedDate)),
            ),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const AppText('All day'),
            value: allDay,
            onChanged: busy
                ? null
                : (value) => ref.read(_allDayProvider.notifier).set(value),
          ),
          if (!allDay) ...[
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : () => pickTime(true),
                  icon: const Icon(Icons.schedule),
                  label: AppText('Start: ${timeLabel(start)}'),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : () => pickTime(false),
                  icon: const Icon(Icons.schedule),
                  label: AppText('End: ${timeLabel(end)}'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const AppText(
              'Includes bookings starting at or after Start and before End, on the selected date.',
            ),
            if (minutes(start) >= minutes(end))
              AppText(
                'End time must be after start time.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final format in ['pdf', 'xlsx'])
                FilledButton.icon(
                  onPressed: busy || (!allDay && minutes(start) >= minutes(end))
                      ? null
                      : () => download(format),
                  icon: const Icon(Icons.download_outlined),
                  label: AppText(
                    format == 'pdf' ? 'Download PDF' : 'Download Excel',
                  ),
                ),
            ],
          ),
          if (busy) ...[
            const SizedBox(height: 12),
            const AppText('Preparing report…'),
          ],
        ],
      ),
    );
  }
}
