import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import 'dart:async';

import 'availability_state.dart';

import 'package:flutter/material.dart';
import '../../core/widgets/mobile_reference.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bootstrap/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../core/localization/app_language.dart';
import '../../core/utils/visit_clock.dart';
import '../../core/widgets/components.dart';
import 'assignment_repository.dart';

class AssignmentPage extends ConsumerStatefulWidget {
  const AssignmentPage({super.key, this.staff = false, this.bookingId});
  final String? bookingId;
  final bool staff;
  @override
  ConsumerState<AssignmentPage> createState() => _AssignmentPageState();
}

class _AssignmentPageState extends ConsumerState<AssignmentPage> {
  final _dayProvider = screenValue<String>(VisitClock.today());
  final _searchProvider = screenValue<String>('');
  final _statusProvider = screenValue<String>('All');
  final _khadimProvider = screenValue<String>('All');
  final _timeProvider = screenValue<String>('');
  final _upcomingProvider = screenValue<bool>(false);
  final _busyProvider = screenValue<bool>(false);
  Future<void> transition(Record b, String status) async {
    ref.read(_busyProvider.notifier).set(true);
    try {
      await ref.read(assignmentsRepositoryProvider).call('khadimVisitStatus', {
        'bookingId': b['id'],
        'status': status,
      });
    } catch (e) {
      if (mounted) showError(context, failureMessage(e));
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = ref.watch(_dayProvider);
    final search = ref.watch(_searchProvider);
    final status = ref.watch(_statusProvider);
    final khadim = ref.watch(_khadimProvider);
    final time = ref.watch(_timeProvider);
    final upcoming = ref.watch(_upcomingProvider);
    final busy = ref.watch(_busyProvider);

    final uid = widget.staff ? ref.watch(authProvider).asData?.value?.id : null;
    final mobile = SanctuaryLayout.mobile(context);
    if (widget.bookingId != null) {
      return PageContainer(
        child: AsyncPanel(
          value: ref.watch(assignmentBookingsProvider(uid)),
          onRetry: () => ref.invalidate(assignmentBookingsProvider(uid)),
          builder: (data) {
            final visit = data
                .where((item) => item['id'] == widget.bookingId)
                .firstOrNull;
            if (visit == null) {
              return const EmptyState(title: 'Booking not found');
            }
            final status = serviceLabel(visit),
                canAct =
                    visit['status'] == 'confirmed' ||
                    visit['checkedInAt'] != null;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageHeading(
                  status == 'In progress'
                      ? 'Visit in progress'
                      : 'Visit details',
                  eyebrow: 'My visits',
                ),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusBadge(status),
                      const SizedBox(height: 8),
                      Text(
                        '${visit['visitorName']}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      DetailRow(
                        'Booking reference',
                        '${visit['bookingReference']}',
                      ),
                      DetailRow(
                        'Time · IST',
                        '${VisitClock.timeLabel(visit['startTime'])} – ${VisitClock.timeLabel(visit['endTime'])}',
                      ),
                      DetailRow('Visitors', '${visit['visitors'] ?? '—'}'),
                      DetailRow(
                        'Assigned Khadim',
                        '${(visit['assignment'] as Map?)?['displayName'] ?? '—'}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (status == 'Assigned')
                  SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'Service progress',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        // Premium redesign: a three-step bar with labels.
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            for (final (i, _) in _stages.indexed) ...[
                              if (i > 0) const SizedBox(width: 6),
                              Expanded(
                                child: Container(
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: i <= _stages.indexOf(status)
                                        ? Theme.of(context).colorScheme.primary
                                        : SanctuaryPalette.hairline,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (final (i, stage) in _stages.indexed)
                              Expanded(
                                child: AppText(
                                  stage,
                                  textAlign: i == 0
                                      ? TextAlign.start
                                      : i == _stages.length - 1
                                      ? TextAlign.end
                                      : TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        fontWeight: stage == status
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                      ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                if (status == 'In progress')
                  const MobileCallout(
                    'Service started',
                    'Complete the visit after assisting the visitors.',
                    icon: Icons.check_circle_outline,
                  ),
                const SizedBox(height: 12),
                if (canAct &&
                    (status == 'Assigned' || status == 'In progress')) ...[
                  FilledButton.icon(
                    onPressed: busy
                        ? null
                        : () => transition(
                            visit,
                            status == 'Assigned' ? 'inProgress' : 'completed',
                          ),
                    icon: Icon(
                      status == 'Assigned' ? Icons.play_arrow : Icons.check,
                    ),
                    label: AppText(
                      status == 'Assigned' ? 'Start visit' : 'Complete visit',
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton(
                  onPressed: () => context.go('/khadim'),
                  child: const AppText('Back to visits'),
                ),
              ],
            );
          },
        ),
      );
    }
    return PageContainer(
      onRefresh: () async {
        try {
          await ref
              .refresh(assignmentBookingsProvider(uid).future)
              .timeout(const Duration(seconds: 10));
        } catch (_) {
          // The list keeps its own retry button for failures.
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (mobile && widget.staff)
            PageHeading(
              "Today's visits",
              eyebrow: VisitClock.fullDayLabel(day, AppLanguage.of(context)),
              subtitle: 'Your assigned bookings in India Standard Time.',
            )
          else
            PageHeading(
              widget.staff ? 'Your visits' : 'Khadim assignments',
              eyebrow: 'Visitor care',
              subtitle: mobile
                  ? null
                  : 'Scheduled in India Standard Time · Asia/Kolkata',
            ),
          if (mobile && widget.staff) ...[
            MaqamSegments<bool>(
              value: upcoming,
              children: const {
                false: AppText('Today'),
                true: AppText('Upcoming'),
              },
              onChanged: (v) => ref.read(_upcomingProvider.notifier).set(v),
            ),
            const SizedBox(height: 12),
            TextField(
              style: SanctuaryLayout.inputStyle(context),
              onChanged: (v) => ref.read(_searchProvider.notifier).set(v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                label: AppText('Search visitor or booking'),
              ),
            ),
          ],
          if (!mobile)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.go(
                    widget.staff
                        ? '/khadim/availability'
                        : '/admin/availability',
                  ),
                  icon: const Icon(Icons.event_available_outlined),
                  label: const AppText('Manage availability'),
                ),
                if (!widget.staff)
                  OutlinedButton(
                    onPressed: () => context.go('/admin'),
                    child: const AppText('Administration'),
                  ),
                if (widget.staff) ...[
                  ChoiceChip(
                    label: const AppText('Today'),
                    selected: !upcoming,
                    onSelected: (_) =>
                        ref.read(_upcomingProvider.notifier).set(false),
                  ),
                  ChoiceChip(
                    label: const AppText('Upcoming'),
                    selected: upcoming,
                    onSelected: (_) =>
                        ref.read(_upcomingProvider.notifier).set(true),
                  ),
                ],
              ],
            ),
          if (!mobile) const SizedBox(height: 20),
          if (!widget.staff)
            SurfaceCard(
              child: Column(
                children: [
                  TextField(
                    style: SanctuaryLayout.inputStyle(context),
                    onChanged: (v) => ref.read(_searchProvider.notifier).set(v),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      label: AppText('Search visitor or booking'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final d = await pickMaqamDate(
                            context: context,
                            initialDate: DateTime.parse(day),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (d != null) {
                            ref
                                .read(_dayProvider.notifier)
                                .set(VisitClock.dayKey(d));
                          }
                        },
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: AppText(VisitClock.dayLabel(day)),
                      ),
                      if (mobile)
                        ExpansionTile(
                          title: const AppText('Filters'),
                          children: [
                            SizedBox(
                              width: 180,
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: status,
                                decoration: InputDecoration(
                                  label: AppText('Service status'),
                                ),
                                items: [
                                  for (final s in [
                                    'All',
                                    'Unassigned',
                                    'Assigned',
                                    'In progress',
                                    'Completed',
                                    'Cancelled',
                                  ])
                                    DropdownMenuItem(
                                      value: s,
                                      child: AppText(
                                        s,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (s) =>
                                    ref.read(_statusProvider.notifier).set(s!),
                              ),
                            ),
                            SizedBox(
                              width: 180,
                              child: TextField(
                                style: SanctuaryLayout.inputStyle(context),
                                onChanged: (v) =>
                                    ref.read(_timeProvider.notifier).set(v),
                                decoration: InputDecoration(
                                  label: AppText('Time (HH:mm)'),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 200,
                              child: AsyncPanel(
                                value: ref.watch(assignmentStaffProvider),
                                builder: (staff) =>
                                    DropdownButtonFormField<String>(
                                      isExpanded: true,
                                      initialValue: khadim,
                                      decoration: InputDecoration(
                                        label: AppText('Khadim'),
                                      ),
                                      items: [
                                        const DropdownMenuItem(
                                          value: 'All',
                                          child: AppText('All'),
                                        ),
                                        for (final k in staff)
                                          DropdownMenuItem(
                                            value: k['id'] as String,
                                            child: Text(k['name'] as String),
                                          ),
                                      ],
                                      onChanged: (s) => ref
                                          .read(_khadimProvider.notifier)
                                          .set(s!),
                                    ),
                              ),
                            ),
                          ],
                        )
                      else ...[
                        SizedBox(
                          width: 180,
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: status,
                            decoration: InputDecoration(
                              label: AppText('Service status'),
                            ),
                            items: [
                              for (final s in [
                                'All',
                                'Unassigned',
                                'Assigned',
                                'In progress',
                                'Completed',
                                'Cancelled',
                              ])
                                DropdownMenuItem(
                                  value: s,
                                  child: AppText(
                                    s,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (s) =>
                                ref.read(_statusProvider.notifier).set(s!),
                          ),
                        ),
                        SizedBox(
                          width: 180,
                          child: TextField(
                            style: SanctuaryLayout.inputStyle(context),
                            onChanged: (v) =>
                                ref.read(_timeProvider.notifier).set(v),
                            decoration: InputDecoration(
                              label: AppText('Time (HH:mm)'),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 200,
                          child: AsyncPanel(
                            value: ref.watch(assignmentStaffProvider),
                            builder: (staff) => DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: khadim,
                              decoration: InputDecoration(
                                label: AppText('Khadim'),
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: 'All',
                                  child: AppText('All'),
                                ),
                                for (final k in staff)
                                  DropdownMenuItem(
                                    value: k['id'] as String,
                                    child: Text(k['name'] as String),
                                  ),
                              ],
                              onChanged: (s) =>
                                  ref.read(_khadimProvider.notifier).set(s!),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          AsyncPanel(
            value: ref.watch(assignmentBookingsProvider(uid)),
            onRetry: () => ref.invalidate(assignmentBookingsProvider(uid)),
            builder: (data) {
              final bookings =
                  data.where((b) {
                    final a = b['assignment'] as Map?;
                    return (widget.staff
                            ? (upcoming
                                  ? '${b['visitDate']}'.compareTo(day) > 0
                                  : b['visitDate'] == day)
                            : b['visitDate'] == day) &&
                        (status == 'All' || serviceLabel(b) == status) &&
                        (khadim == 'All' || a?['khadimId'] == khadim) &&
                        (time.isEmpty || '${b['startTime']}'.contains(time)) &&
                        ('${b['visitorName']} ${b['bookingReference']} ${b['tokenStart']}'
                            .toLowerCase()
                            .contains(search.toLowerCase()));
                  }).toList()..sort(
                    (a, b) =>
                        (a['startAt'] as num).compareTo(b['startAt'] as num),
                  );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!mobile)
                    Text(
                      '${bookings.length} ${tr(context, 'visits')} · ${bookings.where((b) => serviceLabel(b) == 'In progress').length} ${tr(context, 'in progress')}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  const SizedBox(height: 12),
                  if (bookings.isEmpty)
                    const EmptyState(
                      title: 'No visits to show',
                      detail: 'Try another date or filter.',
                    ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth > 1000
                          ? 3
                          : constraints.maxWidth > 680
                          ? 2
                          : 1;
                      return Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          for (final b in bookings)
                            if (mobile && widget.staff)
                              ListTile(
                                key: ValueKey('assigned-visit-${b['id']}'),
                                tileColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    SanctuaryRadius.md,
                                  ),
                                  side: BorderSide(
                                    color: Theme.of(context).dividerColor,
                                  ),
                                ),
                                title: Text('${b['visitorName']}'),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${VisitClock.timeLabel(b['startTime'])} · ${b['bookingReference'] ?? '—'}',
                                    ),
                                    if (MediaQuery.textScalerOf(
                                          context,
                                        ).scale(14) >
                                        20)
                                      StatusBadge(serviceLabel(b)),
                                  ],
                                ),
                                trailing:
                                    MediaQuery.textScalerOf(context).scale(14) >
                                        20
                                    ? null
                                    : StatusBadge(serviceLabel(b)),
                                onTap: () => context.go(
                                  '/khadim/visits/${Uri.encodeComponent(b['id'])}',
                                ),
                              )
                            else if (mobile)
                              SizedBox(
                                width: constraints.maxWidth,
                                child: SurfaceCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${b['visitorName']}',
                                              style: Theme.of(
                                                context,
                                              ).textTheme.titleMedium,
                                            ),
                                          ),
                                          Flexible(
                                            child: StatusBadge(
                                              (b['assignment']
                                                          as Map?)?['conflict'] ==
                                                      true
                                                  ? 'Needs review'
                                                  : serviceLabel(b),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '${VisitClock.timeLabel(b['startTime'])} · ${b['bookingReference'] ?? ''}',
                                      ),
                                      if ((b['assignment']
                                              as Map?)?['displayName'] !=
                                          null)
                                        Text(
                                          '${(b['assignment'] as Map)['displayName']}',
                                        ),
                                      if ((b['status'] == 'confirmed' ||
                                              b['checkedInAt'] != null) &&
                                          serviceLabel(b) != 'Completed') ...[
                                        const SizedBox(height: 12),
                                        FilledButton.icon(
                                          onPressed: () =>
                                              showAdaptiveDialog<void>(
                                                context: context,
                                                builder: (_) =>
                                                    AssignDialog(booking: b),
                                              ),
                                          icon: const Icon(
                                            Icons.person_add_alt,
                                          ),
                                          label: AppText(
                                            (b['assignment']
                                                        as Map?)?['khadimId'] ==
                                                    null
                                                ? 'Assign Khadim'
                                                : 'Reassign Khadim',
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              )
                            else
                              SizedBox(
                                width:
                                    (constraints.maxWidth -
                                        16 * (columns - 1)) /
                                    columns,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: SurfaceCard(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: [
                                            StatusBadge(
                                              tr(context, serviceLabel(b)),
                                            ),
                                            StatusBadge(
                                              '${tr(context, 'Booking')}: ${tr(context, '${b['status']}')}',
                                              neutral: true,
                                            ),
                                            if ((b['assignment']
                                                    as Map?)?['conflict'] ==
                                                true)
                                              const StatusBadge(
                                                'Needs review',
                                                danger: true,
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          '${b['visitorName']}',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleLarge,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '${tr(context, 'Visitor phone number')}: ${b['visitorPhone'] ?? tr(context, 'Not recorded')}',
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${b['bookingReference']} · ${tr(context, 'Token')} ${b['tokenStart'] ?? '—'}',
                                        ),
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 20,
                                          runSpacing: 8,
                                          children: [
                                            AppText(
                                              VisitClock.dayLabel(
                                                '${b['visitDate']}',
                                              ),
                                            ),
                                            Text(
                                              '${VisitClock.timeLabel('${b['startTime']}')} – ${VisitClock.timeLabel('${b['endTime']}')}',
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        AppText(
                                          (b['assignment']
                                                      as Map?)?['displayName']
                                                  as String? ??
                                              'Khadim assignment pending',
                                        ),
                                        const SizedBox(height: 16),
                                        if (!widget.staff &&
                                            (b['status'] == 'confirmed' ||
                                                b['checkedInAt'] != null) &&
                                            serviceLabel(b) != 'Completed')
                                          FilledButton.icon(
                                            onPressed: () =>
                                                showAdaptiveDialog<void>(
                                                  context: context,
                                                  barrierDismissible: true,
                                                  builder: (_) =>
                                                      AssignDialog(booking: b),
                                                ),
                                            icon: const Icon(
                                              Icons.person_add_alt,
                                            ),
                                            label: AppText(
                                              (b['assignment']
                                                          as Map?)?['khadimId'] ==
                                                      null
                                                  ? 'Assign Khadim'
                                                  : 'Review assignment',
                                            ),
                                          ),
                                        if (widget.staff &&
                                            (b['status'] == 'confirmed' ||
                                                b['checkedInAt'] != null))
                                          Wrap(
                                            spacing: 8,
                                            children: [
                                              if (serviceLabel(b) == 'Assigned')
                                                FilledButton(
                                                  onPressed: busy
                                                      ? null
                                                      : () => transition(
                                                          b,
                                                          'inProgress',
                                                        ),
                                                  child: const AppText(
                                                    'Start visit',
                                                  ),
                                                ),
                                              if (serviceLabel(b) ==
                                                  'In progress')
                                                FilledButton(
                                                  onPressed: busy
                                                      ? null
                                                      : () => transition(
                                                          b,
                                                          'completed',
                                                        ),
                                                  child: const AppText(
                                                    'Complete visit',
                                                  ),
                                                ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                        ],
                      );
                    },
                  ),
                  if (mobile && widget.staff)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: OutlinedButton.icon(
                        onPressed: () => context.go('/khadim/availability'),
                        icon: const Icon(Icons.event_available),
                        label: const AppText('Manage my availability'),
                      ),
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

class AssignDialog extends ConsumerStatefulWidget {
  const AssignDialog({super.key, required this.booking});
  final Record booking;
  @override
  ConsumerState<AssignDialog> createState() => _AssignDialogState();
}

class _AssignDialogState extends ConsumerState<AssignDialog> {
  final reason = TextEditingController();
  final _candidatesProvider = screenValue<List<Record>?>(null);
  final _selectedProvider = screenValue<String?>(null);
  final _errorProvider = screenValue<String?>(null);
  final _busyProvider = screenValue<bool>(false);
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final result = await ref.read(assignmentsRepositoryProvider).call(
        'assignmentCandidates',
        {'bookingId': widget.booking['id']},
      );
      if (mounted) {
        ref
            .read(_candidatesProvider.notifier)
            .set(
              (result['candidates'] as List)
                  .map((x) => Map<String, dynamic>.from(x as Map))
                  .toList(),
            );
      }
    } catch (e) {
      if (mounted) ref.read(_errorProvider.notifier).set(failureMessage(e));
    }
  }

  Future<void> save({bool remove = false}) async {
    ref.read(_busyProvider.notifier).set(true);
    ref.read(_errorProvider.notifier).set(null);

    try {
      await ref.read(assignmentsRepositoryProvider).call('adminAssignKhadim', {
        'bookingId': widget.booking['id'],
        'khadimId': remove ? null : ref.read(_selectedProvider),
        'reason': reason.text,
        'revision': (widget.booking['assignment'] as Map?)?['revision'] ?? 0,
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ref.read(_errorProvider.notifier).set(failureMessage(e));
      await load();
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final candidates = ref.watch(_candidatesProvider);
    final selected = ref.watch(_selectedProvider);
    final error = ref.watch(_errorProvider);
    final busy = ref.watch(_busyProvider);

    ref.listen(assignmentSchedulesProvider(null), (previous, next) {
      if (previous != null && next.hasValue) load();
    });
    ref.listen(assignmentBookingsProvider(null), (previous, next) {
      if (previous != null && next.hasValue) load();
    });
    final assigned =
        (widget.booking['assignment'] as Map?)?['khadimId'] != null;
    return MaqamAlertDialog(
      pageTitle: assigned ? 'Reassign Khadim' : 'Assign Khadim',
      pageEyebrow: 'Assignment detail',
      title: AppText(assigned ? 'Reassign Khadim' : 'Assign Khadim'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${widget.booking['visitorName']} · ${widget.booking['bookingReference']}',
              ),
              const SizedBox(height: 8),
              AppText('Availability for the selected booking time'),
              Text(
                '${widget.booking['visitDate']} · ${VisitClock.timeLabel('${widget.booking['startTime']}')} – ${VisitClock.timeLabel('${widget.booking['endTime']}')}',
              ),
              const Divider(height: 28),
              if (candidates == null && error == null)
                const Center(child: CircularProgressIndicator.adaptive()),
              if (candidates != null &&
                  !candidates.any((c) => c['eligible'] == true))
                const AppText('No khadim available for this time'),
              for (final c in candidates ?? <Record>[])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    onPressed: busy || c['eligible'] != true
                        ? null
                        : () => ref
                              .read(_selectedProvider.notifier)
                              .set(c['uid'] as String),
                    style: OutlinedButton.styleFrom(
                      disabledForegroundColor: AppColors.muted,
                      backgroundColor: selected == c['uid']
                          ? AppColors.mint
                          : null,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Icon(
                            selected == c['uid']
                                ? Icons.check_circle
                                : Icons.person_outline,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${c['name']}'),
                                Text(
                                  '${tr(context, '${c['state']}')} · ${c['workload']}/${c['capacity']} ${tr(context, 'active visits')}',
                                ),
                                if (c['eligible'] != true)
                                  AppText('${c['reason']}'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (assigned)
                TextField(
                  style: SanctuaryLayout.inputStyle(context),
                  controller: reason,
                  maxLength: 500,
                  decoration: InputDecoration(
                    label: AppText('Reason for change'),
                    helperText: tr(
                      context,
                      'Required for reassignment or removal',
                    ),
                  ),
                ),
              if (error != null)
                Semantics(
                  liveRegion: true,
                  child: AppText(
                    error,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const AppText('Cancel'),
        ),
        if (assigned)
          TextButton(
            onPressed: busy ? null : () => save(remove: true),
            child: const AppText('Remove assignment'),
          ),
        FilledButton(
          onPressed: busy || selected == null ? null : save,
          child: AppText(busy ? 'Saving…' : 'Confirm assignment'),
        ),
      ],
    );
  }
}

final _availabilityMinute = Provider.autoDispose<int>((ref) {
  final now = DateTime.now();
  final next = DateTime.fromMillisecondsSinceEpoch(
    (now.millisecondsSinceEpoch ~/ 60000 + 1) * 60000,
  );
  final timer = Timer(next.difference(now), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return now.millisecondsSinceEpoch;
});

class AvailabilityPage extends ConsumerStatefulWidget {
  const AvailabilityPage({super.key, this.staff = false});
  final bool staff;
  @override
  ConsumerState<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends ConsumerState<AvailabilityPage> {
  final _dayProvider = screenValue<String>(VisitClock.today());
  final _uidProvider = screenValue<String>('');
  final _availableProvider = screenValue<bool?>(null);
  final _busyProvider = screenValue<bool>(false);
  final _acknowledgeProvider = screenValue<bool>(false);
  final _errorProvider = screenValue<String?>(null);
  final hours = TextEditingController(text: '07:00-19:00'),
      breaks = TextEditingController(),
      unavailable = TextEditingController(),
      capacity = TextEditingController(text: '1');
  @override
  void dispose() {
    for (final c in [hours, breaks, unavailable, capacity]) {
      c.dispose();
    }
    super.dispose();
  }

  List<Record> ranges(String value) => value.trim().isEmpty
      ? []
      : value.split(',').map((v) {
          final pair = v.trim().split('-');
          if (pair.length != 2) throw const FormatException('Use HH:mm-HH:mm');
          return {'start': pair[0].trim(), 'end': pair[1].trim()};
        }).toList();
  void edit(Record s) {
    ref.read(_uidProvider.notifier).set('${s['khadimId']}');
    ref.read(_dayProvider.notifier).set('${s['visitDate']}');
    ref.read(_availableProvider.notifier).set(s['available'] == true);
    capacity.text = '${s['capacity']}';
    String format(dynamic x) =>
        (x as List? ?? []).map((w) => '${w['start']}-${w['end']}').join(', ');
    hours.text = format(s['hours']);
    breaks.text = format(s['breaks']);
    unavailable.text = format(s['unavailable']);
  }

  Future<void> save(bool available) async {
    ref.read(_busyProvider.notifier).set(true);
    ref.read(_errorProvider.notifier).set(null);

    try {
      final self = ref.read(authProvider).asData?.value?.id;
      final result = await ref.read(assignmentsRepositoryProvider).call(
        widget.staff ? 'khadimSetAvailability' : 'adminSaveKhadimSchedule',
        {
          'khadimId': widget.staff ? self : ref.read(_uidProvider),
          'visitDate': ref.read(_dayProvider),
          'available': available,
          'acknowledgeConflicts': ref.read(_acknowledgeProvider),
          if (!widget.staff) ...{
            'hours': ranges(hours.text),
            'breaks': ranges(breaks.text),
            'unavailable': ranges(unavailable.text),
            'capacity': int.parse(capacity.text),
          },
        },
      );
      if (mounted) {
        showMessage(
          context,
          (result['conflicts'] as List? ?? []).isEmpty
              ? 'Availability saved'
              : 'Saved. Affected bookings need admin review.',
        );
        ref.read(_acknowledgeProvider.notifier).set(false);
      }
    } catch (e) {
      if (mounted) ref.read(_errorProvider.notifier).set(failureMessage(e));
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = ref.watch(_dayProvider);
    final uid = ref.watch(_uidProvider);
    final overrideAvailable = ref.watch(_availableProvider);
    final busy = ref.watch(_busyProvider);
    final acknowledge = ref.watch(_acknowledgeProvider);
    final error = ref.watch(_errorProvider);

    final staffNames = widget.staff
        ? <String, String>{}
        : {
            for (final k
                in ref.watch(assignmentStaffProvider).asData?.value ??
                    <Record>[])
              '${k['id']}': '${k['name']}',
          };
    final liveBookings =
        ref
            .watch(
              assignmentBookingsProvider(
                widget.staff ? ref.watch(authProvider).asData?.value?.id : null,
              ),
            )
            .asData
            ?.value ??
        <Record>[];
    final self = widget.staff
        ? ref.watch(authProvider).asData?.value?.id
        : null;
    final schedules = ref.watch(assignmentSchedulesProvider(self));
    final schedule = schedules.asData?.value
        .where(
          (s) =>
              s['visitDate'] == day &&
              s['khadimId'] == (widget.staff ? self : uid),
        )
        .firstOrNull;
    final available =
        overrideAvailable ?? (schedule?['available'] as bool? ?? true);
    String formattedRange(dynamic values) => (values as List? ?? [])
        .map(
          (w) =>
              "${VisitClock.timeLabel('${w['start']}')}–${VisitClock.timeLabel('${w['end']}')}",
        )
        .join(', ');
    return PageContainer(
      width: 900,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeading(
            SanctuaryLayout.mobile(context)
                ? (widget.staff
                      ? (available ? 'My availability' : 'Mark unavailable')
                      : 'Staff availability')
                : 'Khadim availability',
            eyebrow: 'Working schedule',
            subtitle: SanctuaryLayout.mobile(context)
                ? null
                : 'Availability is checked for each visit. No schedule means off duty.',
          ),
          if (!SanctuaryLayout.mobile(context))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () =>
                    context.go(widget.staff ? '/khadim' : '/admin/assignments'),
                icon: const Icon(Icons.arrow_back),
                label: const AppText('Back to visits'),
              ),
            ),
          if (!SanctuaryLayout.mobile(context)) const SizedBox(height: 12),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.staff)
                  AsyncPanel(
                    value: ref.watch(assignmentStaffProvider),
                    builder: (staff) => DropdownButtonFormField<String>(
                      isExpanded: true,
                      key: ValueKey(uid),
                      initialValue: uid.isEmpty ? null : uid,
                      decoration: InputDecoration(label: AppText('Khadim')),
                      items: [
                        for (final k in staff)
                          DropdownMenuItem(
                            value: '${k['id']}',
                            child: Text('${k['name']}'),
                          ),
                      ],
                      onChanged: busy
                          ? null
                          : (v) => ref.read(_uidProvider.notifier).set(v!),
                    ),
                  ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          final d = await pickMaqamDate(
                            context: context,
                            initialDate: DateTime.parse(day),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (d != null && mounted) {
                            ref.read(_availableProvider.notifier).set(null);
                            ref.read(_acknowledgeProvider.notifier).set(false);
                            ref
                                .read(_dayProvider.notifier)
                                .set(VisitClock.dayKey(d));
                          }
                        },
                  icon: const Icon(Icons.calendar_month),
                  label: AppText(VisitClock.dayLabel(day)),
                ),
                const SizedBox(height: 16),
                if (widget.staff &&
                    SanctuaryLayout.mobile(context) &&
                    schedule != null) ...[
                  DetailRow('Working hours', formattedRange(schedule['hours'])),
                  if ((schedule['breaks'] as List? ?? []).isNotEmpty)
                    DetailRow('Breaks', formattedRange(schedule['breaks'])),
                  DetailRow(
                    'Concurrent visits',
                    "${schedule['capacity'] ?? 1}",
                  ),
                  const Divider(height: 18),
                ],
                if (!widget.staff) ...[
                  for (final item in [
                    (hours, 'Working hours'),
                    (breaks, 'Breaks'),
                    (unavailable, 'Unavailable periods'),
                    (capacity, 'Concurrent visit capacity'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: TextField(
                        style: SanctuaryLayout.inputStyle(context),
                        controller: item.$1,
                        enabled: !busy,
                        decoration: InputDecoration(
                          label: AppText(item.$2),
                          helperText: item.$1 == capacity
                              ? tr(context, 'Default: one overlapping visit')
                              : tr(context, 'HH:mm-HH:mm, separated by commas'),
                        ),
                      ),
                    ),
                ],
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const AppText('Available within working hours'),
                  subtitle: const AppText(
                    'This does not extend your permitted schedule.',
                  ),
                  value: available,
                  onChanged: busy
                      ? null
                      : (v) => ref.read(_availableProvider.notifier).set(v),
                ),
                if (SanctuaryLayout.mobile(context) &&
                    !available &&
                    liveBookings.any(
                      (b) =>
                          b['visitDate'] == day &&
                          (b['assignedKhadimId'] == self ||
                              b['assignedKhadimId'] == uid),
                    ))
                  const MobileCallout(
                    'An assigned visit needs review',
                    'Existing assignments stay assigned. Inform the administrator before changing availability.',
                    warning: true,
                  ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const AppText('Flag affected visits for admin review'),
                  subtitle: SanctuaryLayout.mobile(context)
                      ? null
                      : const AppText(
                          'Existing assignments stay assigned. Inform the administrator before changing availability.',
                        ),
                  value: acknowledge,
                  onChanged: busy
                      ? null
                      : (v) => ref.read(_acknowledgeProvider.notifier).set(v!),
                ),
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: busy || (!widget.staff && uid.isEmpty)
                      ? null
                      : () => save(available),
                  child: AppText(busy ? 'Saving…' : 'Save availability'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          AsyncPanel(
            value: schedules,
            builder: (items) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (items.isEmpty)
                  const EmptyState(
                    title: 'No working schedule configured',
                    detail:
                        'Ask an administrator to configure your schedule first.',
                  ),
                for (final s in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${staffNames[s['khadimId']] ?? tr(context, 'Your schedule')} · ${VisitClock.dayLabel('${s['visitDate']}')}',
                          ),
                          Consumer(
                            builder: (context, ref, _) => StatusBadge(
                              '${tr(context, 'Available now')}: ${tr(context, availabilityNow(s, liveBookings, clock: ref.watch(_availabilityMinute)))}',
                              neutral: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          AppText(
                            s['available'] == true
                                ? 'Available within working hours'
                                : 'Unavailable',
                          ),
                          Text(
                            (s['hours'] as List? ?? [])
                                .map(
                                  (w) =>
                                      '${VisitClock.timeLabel('${w['start']}')} – ${VisitClock.timeLabel('${w['end']}')}',
                                )
                                .join(', '),
                          ),
                          Text('${tr(context, 'Capacity')}: ${s['capacity']}'),
                          TextButton(
                            onPressed: () => edit(s),
                            child: const AppText('Edit schedule'),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _stages = ['Assigned', 'In progress', 'Completed'];
