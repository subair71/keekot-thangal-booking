import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import '../../../core/localization/app_language.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/widgets/components.dart';
import '../../../core/widgets/mobile_reference.dart';
import '../../../core/utils/visit_clock.dart';
import '../../booking/domain/booking_models.dart';
import '../data/slot_closures.dart';
import 'admin_booking_list_row.dart';
import 'admin_bookings_header.dart';
import 'admin_dashboard_navigation.dart';
import 'admin_date_hours.dart';
import 'admin_settings_page.dart';
import 'mobile_dashboard_overview.dart';
import 'admin_home_notices.dart';
import 'admin_slots_page.dart';
import 'admin_export_button.dart';
import 'pass_scanner_dialog.dart';
import '../../../core/widgets/premium.dart';

class AdminPage extends ConsumerWidget {
  const AdminPage({
    super.key,
    this.section = 'dashboard',
    this.export = false,
    this.dateHours = false,
  });
  final bool export, dateHours;
  final String section;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
    if (section == 'slots' && dateHours && SanctuaryLayout.mobile(context)) {
      return PageContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeading('Hours for one date', eyebrow: 'Date exception'),
            AsyncPanel(
              value: ref.watch(configurationProvider),
              onRetry: () => ref.invalidate(configurationProvider),
              builder: (config) =>
                  AdminDateHours(config: config, standalone: true),
            ),
            TextButton(
              onPressed: () => context.go('/admin/slots'),
              child: const AppText('Back to availability'),
            ),
          ],
        ),
      );
    }
    if (section == 'bookings' && user?.admin == true && export) {
      return const PageContainer(child: AdminExportButton(fullPage: true));
    }
    if (section == 'dashboard' &&
        user?.admin == true &&
        SanctuaryLayout.mobile(context)) {
      return const PageContainer(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MobileDashboardHeading(),
            AdminDashboard(compactOverview: true),
            SizedBox(height: 20),
            AdminDashboardNavigation(),
          ],
        ),
      );
    }
    if (section == 'gate' && SanctuaryLayout.mobile(context)) {
      return const PageContainer(child: GateValidation());
    }
    final navigation = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in [
          ('dashboard', 'Overview'),
          ('bookings', 'Bookings'),
          ('slots', 'Slots & closures'),
          if (user?.admin == true) ('notices', 'Important visit notice'),
          ('settings', 'Settings'),
          ('gate', 'Scan visitor pass'),
          if (user?.admin == true) ...[
            ('khadims', 'Khadim accounts'),
            ('assignments', 'Khadim assignments'),
            ('availability', 'Khadim availability'),
          ],
        ])
          if (['khadims', 'assignments', 'availability'].contains(item.$1)
              ? user?.admin == true
              : user?.can(item.$1) == true)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: item.$1 == section ? AppColors.mint : null,
              ),
              onPressed: () => context.go(
                item.$1 == 'dashboard' ? '/admin' : '/admin/${item.$1}',
              ),
              child: AppText(item.$2),
            ),
      ],
    );
    final header = <Widget>[
      PageHeading(
        switch (section) {
          'dashboard' => 'Dashboard',
          'slots' => 'Slots & closures',
          'notices' =>
            SanctuaryLayout.mobile(context)
                ? 'Visit notice'
                : 'Important visit notice',
          'settings' =>
            SanctuaryLayout.mobile(context) ? 'Booking settings' : 'Settings',
          'gate' => 'Visitor entry',
          _ => 'Administration',
        },
        eyebrow: SanctuaryLayout.mobile(context)
            ? 'Administration'
            : AppBrand.name,
      ),
      if (user?.staff == true) ...[
        if (section != 'dashboard' &&
            user?.can('bookings') == true &&
            !SanctuaryLayout.mobile(context))
          const AdminExportButton(),
        if (section != 'dashboard' &&
            user?.can('bookings') == true &&
            !SanctuaryLayout.mobile(context))
          const SizedBox(height: 20),
        // Legacy staff keep their permitted shortcuts; the admin menu now lives
        // on the dashboard, which remains administrator-only.
        if (user?.admin != true)
          if (SanctuaryLayout.mobile(context))
            SurfaceCard(
              padding: 0,
              child: ExpansionTile(
                leading: const Icon(Icons.dashboard_outlined),
                title: AppText(switch (section) {
                  'bookings' => 'Bookings',
                  'slots' => 'Slots & closures',
                  'notices' => 'Important visit notice',
                  'settings' => 'Settings',
                  'gate' => 'Scan visitor pass',
                  _ => 'Overview',
                }),
                childrenPadding: const EdgeInsets.all(12),
                children: [navigation],
              ),
            )
          else
            navigation,
        if (section != 'dashboard' &&
            (!SanctuaryLayout.mobile(context) || user?.admin != true))
          const SizedBox(height: 28),
      ],
    ];
    if (section == 'bookings') {
      return SliverPageContainer(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: const [AdminBookingsHeader(), SizedBox(height: 16)],
            ),
          ),
          const AdminBookings(),
        ],
      );
    }
    return PageContainer(
      onRefresh: switch (section) {
        'slots' => () async {
          ref.invalidate(configurationProvider);
          ref.invalidate(closedDaysProvider);
          ref.invalidate(adminSlotBlocksProvider);
        },
        'notices' || 'settings' || 'gate' => null,
        _ => () async => ref.invalidate(adminDashboardProvider),
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...header,
          switch (section) {
            'slots' => const AdminSlots(),
            'notices' => const AdminHomeNotices(),
            'settings' => const AdminSettings(),
            'gate' => const GateValidation(),
            _ => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (user?.admin == true) ...[
                  const AdminDashboardNavigation(),
                  const SizedBox(height: 28),
                  AppText(
                    'Overview',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),
                ],
                const AdminDashboard(),
              ],
            ),
          },
        ],
      ),
    );
  }
}

class AdminDashboard extends ConsumerWidget {
  const AdminDashboard({super.key, this.compactOverview = false});
  final bool compactOverview;

  static const labels = {
    'bookingsToday': 'Bookings today',
    'visitorsToday': 'Visitors today',
    'upcoming': 'Upcoming bookings',
    'availableSlots': 'Available slots today',
    'fullSlots': 'Full slots today',
    'cancelled': 'Cancellations today',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncPanel(
    value: ref.watch(adminDashboardProvider),
    onRetry: () => ref.invalidate(adminDashboardProvider),
    builder: (data) => compactOverview
        ? MobileDashboardOverview(
            labels: labels,
            values: data,
            onRefresh: () => ref.invalidate(adminDashboardProvider),
          )
        : Column(
            children: [
              LayoutBuilder(
                builder: (context, c) {
                  final cols = c.maxWidth > 900
                      ? 3
                      : c.maxWidth > 550 ||
                            (SanctuaryLayout.mobile(context) &&
                                MediaQuery.textScalerOf(context).scale(1) <=
                                    1.3)
                      ? 2
                      : 1;
                  return Wrap(
                    spacing: 18,
                    runSpacing: 18,
                    children: [
                      for (final item in labels.entries)
                        SizedBox(
                          width: (c.maxWidth - 18 * (cols - 1)) / cols,
                          child: SurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(item.value),
                                const SizedBox(height: 12),
                                AppText(
                                  '${data[item.key] ?? 0}',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.displayLarge,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(adminDashboardProvider),
                icon: const Icon(Icons.refresh),
                label: const AppText('Refresh overview'),
              ),
            ],
          ),
  );
}

class AdminBookings extends ConsumerStatefulWidget {
  const AdminBookings({super.key});
  @override
  ConsumerState<AdminBookings> createState() => _AdminBookingsState();
}

class _AdminBookingsState extends ConsumerState<AdminBookings> {
  final _dayProvider = screenValue<String>(VisitClock.today());
  final _searchProvider = screenValue<String>('');
  final _statusFilterProvider = screenValue<String>('all');
  final _busyProvider = screenValue<bool>(false);

  void changeDay(int offset) {
    final date = DateTime.parse(
      ref.read(_dayProvider),
    ).add(Duration(days: offset));
    ref.read(_dayProvider.notifier).set(VisitClock.dayKey(date));
  }

  Future<void> updateBooking(VisitBooking booking, String action) async {
    if (ref.read(_busyProvider)) return;
    if (action == 'cancelled' &&
        !await confirmDialog(
          context,
          'Cancel this booking?',
          'The visitor will receive a booking update.',
          confirmLabel: 'Cancel booking',
        )) {
      return;
    }
    if (!mounted || ref.read(_busyProvider)) return;
    ref.read(_busyProvider.notifier).set(true);
    try {
      if (action == 'cancelled') {
        await ref
            .read(bookingRepositoryProvider)
            .cancel(booking.id, 'Cancelled by administration');
      } else {
        await ref
            .read(adminRepositoryProvider)
            .setBookingStatus(booking.id, action);
      }
      if (!mounted) return;
      ref.invalidate(adminDashboardProvider);
      ref.invalidate(availabilityProvider(booking.visitDate));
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
    final statusFilter = ref.watch(_statusFilterProvider);
    final busy = ref.watch(_busyProvider);

    final value = ref.watch(adminBookingsProvider(day));
    Widget status() => SliverToBoxAdapter(
      child: AsyncPanel<List<VisitBooking>>(
        value: value,
        onRetry: () => ref.invalidate(adminBookingsProvider(day)),
        builder: (_) => const SizedBox.shrink(),
      ),
    );
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton.outlined(
                    key: const ValueKey('booking-previous-day'),
                    tooltip: tr(context, 'Previous day'),
                    onPressed: day.compareTo('2020-01-01') <= 0
                        ? null
                        : () => changeDay(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                      ),
                      onPressed: () async {
                        final picked = await pickMaqamDate(
                          context: context,
                          initialDate: DateTime.parse(day),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null && mounted) {
                          ref
                              .read(_dayProvider.notifier)
                              .set(VisitClock.dayKey(picked));
                        }
                      },
                      icon: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: AppText(
                        VisitClock.dayLabel(day),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    key: const ValueKey('booking-next-day'),
                    tooltip: tr(context, 'Next day'),
                    onPressed: day.compareTo('2100-01-01') >= 0
                        ? null
                        : () => changeDay(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                style: SanctuaryLayout.inputStyle(context),
                key: const ValueKey('booking-search'),
                onChanged: (v) => ref
                    .read(_searchProvider.notifier)
                    .set(v.toLowerCase().trim()),
                decoration: InputDecoration(
                  hintText: tr(context, 'Search name, phone or reference'),
                  hintStyle: const TextStyle(fontSize: 12),
                  fillColor: AppColors.white,
                  prefixIcon: const Icon(Icons.search, size: 20),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final item in const [
                    ('all', 'All'),
                    ('confirmed', 'Confirmed'),
                    ('expired', 'Expired'),
                    ('completed', 'Attended'),
                    ('cancelled', 'Cancelled'),
                    ('noShow', 'No-show'),
                  ])
                    ChoiceChip(
                      key: ValueKey('booking-filter-${item.$1}'),
                      label: AppText(item.$2),
                      selected: statusFilter == item.$1,
                      showCheckmark: false,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onSelected: (_) =>
                          ref.read(_statusFilterProvider.notifier).set(item.$1),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              AppText(
                'Visitor bookings',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
        value.when(
          loading: status,
          error: (_, _) => status(),
          data: (all) {
            final bookings = all
                .where(
                  (b) =>
                      (statusFilter == 'all' || b.status == statusFilter) &&
                      '${b.reference} ${b.visitorName} ${b.visitorPhone}'
                          .toLowerCase()
                          .contains(search),
                )
                .toList();
            if (bookings.isEmpty) {
              return const SliverToBoxAdapter(
                child: EmptyState(title: 'No matching bookings'),
              );
            }
            final indexes = {
              for (var i = 0; i < bookings.length; i++) bookings[i].id: i,
            };
            return SliverList.separated(
              itemCount: bookings.length,
              findItemIndexCallback: (key) =>
                  key is ValueKey<String> ? indexes[key.value] : null,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final booking = bookings[index];
                return Material(
                  key: ValueKey(booking.id),
                  color: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
                    side: const BorderSide(color: AppColors.outline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: AdminBookingListRow(
                    booking: booking,
                    busy: busy,
                    onAction: (action) => updateBooking(booking, action),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class GateValidation extends ConsumerStatefulWidget {
  const GateValidation({super.key});
  @override
  ConsumerState<GateValidation> createState() => _GateValidationState();
}

class _GateValidationState extends ConsumerState<GateValidation> {
  final token = TextEditingController();
  final _resultProvider = screenValue<Map<String, dynamic>?>(null);
  final _busyProvider = screenValue<bool>(false);
  final _errorProvider = screenValue<String?>(null);
  @override
  void dispose() {
    token.dispose();
    super.dispose();
  }

  Future<void> scanPass() async {
    final scanned = await showAdaptiveDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const PassScannerDialog(),
    );
    if (!mounted || scanned == null) return;
    token.text = scanned;
    await validate(true);
  }

  Future<void> validate(bool checkIn) async {
    if (ref.read(_busyProvider)) return;
    final scanned = token.text.trim();
    if (!RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(scanned)) {
      AppHaptics.warning();
      ref.read(_resultProvider.notifier).set(null);
      ref
          .read(_errorProvider.notifier)
          .set('This is not a valid visitor pass QR code.');

      return;
    }

    ref.read(_resultProvider.notifier).set(null);
    ref.read(_busyProvider.notifier).set(true);
    ref.read(_errorProvider.notifier).set(null);

    try {
      final response = await ref
          .read(adminRepositoryProvider)
          .validatePass(scanned, checkIn);
      if (mounted) {
        ref.read(_resultProvider.notifier).set(response);
        if (response['valid'] == true) {
          AppHaptics.success();
        } else {
          AppHaptics.warning();
        }
        if (response['valid'] == true && response['status'] == 'completed') {
          ref.invalidate(adminDashboardProvider);
        }
      }
    } catch (e) {
      if (mounted) {
        AppHaptics.warning();
        ref.read(_errorProvider.notifier).set(failureMessage(e));
      }
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(_resultProvider);
    final busy = ref.watch(_busyProvider);
    final error = ref.watch(_errorProvider);
    if (SanctuaryLayout.mobile(context)) {
      final khadim = ref.watch(authProvider).asData?.value?.khadim == true;
      final used =
          result != null &&
          result['valid'] != true &&
          (result['reason'] == 'used' ||
              result['status'] == 'completed' ||
              result['reason'] == 'already-used' ||
              result['reason'] == 'already_used');
      final admitted =
          result?['valid'] == true && result?['status'] == 'completed';
      final hasResult = result != null;
      final title = used
          ? 'Entry not valid'
          : admitted
          ? 'Gate result'
          : khadim
          ? 'Check visitor pass'
          : 'Scan visitor pass';
      final showInput = !hasResult;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeading(
            title,
            eyebrow: used
                ? 'Gate result'
                : khadim
                ? 'Gate permission'
                : 'Visitor entry',
          ),
          if (showInput) ...[
            if (!khadim) ...[
              Semantics(
                button: true,
                label: tr(context, 'Scan visitor pass'),
                // Premium redesign: a dark viewfinder with gold corners.
                child: Material(
                  color: premiumHeaderColor(
                    Theme.of(context).colorScheme.primary,
                  ),
                  borderRadius: BorderRadius.circular(SanctuaryRadius.xl),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: busy ? null : scanPass,
                    child: const SizedBox(
                      height: 190,
                      child: CustomPaint(
                        painter: _ViewfinderCorners(),
                        child: Center(
                          child: Icon(
                            Icons.qr_code_scanner,
                            size: 60,
                            color: SanctuaryPalette.accentTint,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const AppText('Camera access is required to scan a pass.'),
              const SizedBox(height: 12),
            ],
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!khadim)
                    AppText(
                      'Manual entry',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  TextField(
                    style: SanctuaryLayout.inputStyle(context),
                    enabled: !busy,
                    controller: token,
                    onSubmitted: (_) => validate(false),
                    decoration: const InputDecoration(
                      label: AppText('Pass QR token'),
                      prefixIcon: Icon(Icons.qr_code),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: busy ? null : () => validate(false),
                        child: const AppText('Check pass'),
                      ),
                      if (!khadim)
                        FilledButton(
                          onPressed: busy ? null : () => validate(true),
                          child: const AppText('Verify and confirm visit'),
                        ),
                      if (khadim)
                        TextButton.icon(
                          onPressed: busy ? null : scanPass,
                          icon: const Icon(Icons.qr_code_scanner),
                          label: const AppText('Scan visitor pass'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            MobileCallout(
              used
                  ? 'Pass already used'
                  : result['valid'] == true
                  ? (admitted ? 'Visit confirmed' : 'Valid for entry')
                  : 'Not valid for entry',
              used
                  ? 'This pass has already been used for admission.'
                  : (admitted
                        ? 'Attendance has been recorded.'
                        : result['valid'] == true
                        ? 'Review the visit details.'
                        : switch (result['reason'] ?? result['status']) {
                            'cancelled' => 'This booking has been cancelled.',
                            'too_early' =>
                              'This pass is not yet valid. Check the scheduled visit time.',
                            'expired' =>
                              'The visit time for this pass has expired.',
                            _ =>
                              'This pass is not valid for entry. Check the booking and visit time.',
                          }),
              warning: result['valid'] != true,
              icon: result['valid'] == true
                  ? Icons.verified_outlined
                  : Icons.warning_amber,
            ),
            const SizedBox(height: 12),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (result['visitorName'] != null)
                    Text(
                      '${result['visitorName']}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  if (result['bookingReference'] != null)
                    DetailRow('Reference', '${result['bookingReference']}'),
                  if (result['visitDate'] != null)
                    DetailRow(
                      'Visit date',
                      VisitClock.dayLabel('${result['visitDate']}'),
                    ),
                  if (result['timeSlot'] != null || result['startTime'] != null)
                    DetailRow(
                      'Time · IST',
                      result['timeSlot']?.toString() ??
                          '${VisitClock.timeLabel(result['startTime'])} – ${VisitClock.timeLabel(result['endTime'])}',
                    ),
                  if (result['tokenStart'] != null)
                    DetailRow(
                      'Token',
                      '${result['tokenStart']}–${result['tokenEnd'] ?? result['tokenStart']}',
                    ),
                  if (result['visitorCount'] != null)
                    DetailRow('Visitors', '${result['visitorCount']}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (result['valid'] == true && !admitted) ...[
              FilledButton(
                onPressed: busy ? null : () => validate(true),
                child: const AppText('Verify and confirm visit'),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () {
                      token.clear();
                      ref.read(_resultProvider.notifier).set(null);
                    },
              icon: const Icon(Icons.qr_code_scanner),
              label: const AppText('Scan next pass'),
            ),
          ],
          if (error != null) Semantics(liveRegion: true, child: AppText(error)),
          if (busy) const LinearProgressIndicator(),
        ],
      );
    }
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (SanctuaryLayout.mobile(context) && result == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: SanctuaryPalette.admin,
                    borderRadius: BorderRadius.circular(SanctuaryRadius.md),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(SanctuaryRadius.md),
                      onTap: busy ? null : scanPass,
                      child: const SizedBox(
                        height: 132,
                        child: Center(
                          child: Icon(
                            Icons.qr_code_scanner,
                            size: 72,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              AppText(
                'Scan and confirm visit',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              const AppText(
                'Scan the QR code on the visitor pass. A valid pass automatically confirms attendance during the allowed arrival and visit time.',
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: busy ? null : scanPass,
                icon: const Icon(Icons.qr_code_scanner),
                label: const AppText('Scan visitor pass'),
              ),
              const SizedBox(height: 20),
              TextField(
                style: SanctuaryLayout.inputStyle(context),
                enabled: !busy,
                controller: token,
                onChanged: (_) => ref.read(_resultProvider.notifier).set(null),
                onSubmitted: (_) => busy ? null : validate(true),
                decoration: InputDecoration(
                  label: AppText('Or paste the pass QR token'),
                  prefixIcon: Icon(Icons.qr_code_scanner),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  OutlinedButton(
                    onPressed: busy ? null : () => validate(false),
                    child: const AppText('Check pass'),
                  ),
                  FilledButton(
                    onPressed: busy || result?['status'] == 'completed'
                        ? null
                        : () => validate(true),
                    child: const AppText('Verify and confirm visit'),
                  ),
                ],
              ),
              if (busy)
                const Padding(
                  padding: EdgeInsets.only(top: 20),
                  child: LinearProgressIndicator(),
                ),
              if (error != null) ...[
                const SizedBox(height: 20),
                AppText(error, style: const TextStyle(color: AppColors.error)),
              ],
              if (result != null) ...[
                const SizedBox(height: 24),
                StatusBadge(
                  result['valid'] == true
                      ? (result['status'] == 'completed'
                            ? 'Visit confirmed'
                            : 'Valid for entry')
                      : 'Not valid for entry',
                  danger: result['valid'] != true,
                ),
                const SizedBox(height: 12),
                if (result['valid'] != true)
                  AppText(switch (result['reason'] ?? result['status']) {
                    'already_used' || 'completed' =>
                      'This pass has already been used. Do not admit again.',
                    'cancelled' => 'This booking has been cancelled.',
                    'too_early' =>
                      'This pass is not yet valid. Check the scheduled visit time.',
                    'expired' => 'The visit time for this pass has expired.',
                    _ =>
                      'This pass is not valid for entry. Check the booking and visit time.',
                  }),
                if (result['bookingReference'] != null)
                  AppText(
                    "${result['bookingReference']}\n${result['visitDate']} · ${result['timeSlot']}\n${tr(context, '${result['visitorCount']} visitors')} · ${tr(context, '${result['status']}')}",
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewfinderCorners extends CustomPainter {
  const _ViewfinderCorners();

  @override
  void paint(Canvas canvas, Size size) {
    const arm = 34.0, inset = 26.0;
    final side = size.height - inset * 2;
    final left = (size.width - side) / 2, top = inset;
    final right = left + side, bottom = top + side;
    final paint = Paint()
      ..color = SanctuaryPalette.accentTint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final (x, y, dx, dy) in [
      (left, top, 1.0, 1.0),
      (right, top, -1.0, 1.0),
      (left, bottom, 1.0, -1.0),
      (right, bottom, -1.0, -1.0),
    ]) {
      canvas
        ..drawLine(Offset(x, y), Offset(x + arm * dx, y), paint)
        ..drawLine(Offset(x, y), Offset(x, y + arm * dy), paint);
    }
  }

  @override
  bool shouldRepaint(_ViewfinderCorners oldDelegate) => false;
}
