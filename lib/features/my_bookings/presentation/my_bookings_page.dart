import 'package:keekot_thangal/app/router/mobile_destinations.dart';
import 'package:keekot_thangal/core/state/screen_value.dart';

import '../../nikah/presentation/nikah_widgets.dart';
import '../../booking/domain/booking_models.dart';
import '../../booking/presentation/visit_notice_dialog.dart';

import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/components.dart';
import '../../../core/utils/visit_clock.dart';
import 'pass_card.dart';
import '../../../core/widgets/mobile_reference.dart';
import '../../notifications/presentation/notifications_page.dart';

class MyBookingsPage extends ConsumerStatefulWidget {
  const MyBookingsPage({super.key});
  @override
  ConsumerState<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends ConsumerState<MyBookingsPage> {
  final _pastProvider = screenValue<bool>(false);
  @override
  Widget build(BuildContext context) {
    final past = ref.watch(_pastProvider);
    final value = ref.watch(myBookingsProvider);
    Widget status() => SliverToBoxAdapter(
      child: AsyncPanel<List<VisitBooking>>(
        value: value,
        onRetry: () => ref.invalidate(myBookingsProvider),
        builder: (_) => const SizedBox.shrink(),
      ),
    );
    return SliverPageContainer(
      width: 1000,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeading(
                SanctuaryLayout.mobile(context)
                    ? 'My bookings'
                    : 'My bookings & passes',
                eyebrow: SanctuaryLayout.mobile(context)
                    ? 'Visitor account'
                    : 'Your visits',
                subtitle: SanctuaryLayout.mobile(context)
                    ? null
                    : 'Everything you need for your next visit.',
              ),
              if (!SanctuaryLayout.mobile(context)) const NikahHomeCard(),
              SanctuaryChoices<bool>(
                options: const {false: 'Upcoming', true: 'Past bookings'},
                value: past,
                onChanged: (value) =>
                    ref.read(_pastProvider.notifier).set(value),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
        value.when(
          loading: status,
          error: (_, _) => status(),
          data: (bookings) {
            final items = bookings
                .where((b) => past ? !b.upcoming : b.upcoming)
                .toList();
            if (items.isEmpty) {
              return SliverToBoxAdapter(
                child: EmptyState(
                  title: past ? 'No past bookings' : 'No upcoming bookings',
                  detail: 'Your visits will appear here.',
                  action: FilledButton(
                    onPressed: () => startVisitorBooking(context),
                    child: const AppText('Book a visit'),
                  ),
                ),
              );
            }
            final indexes = {
              for (var i = 0; i < items.length; i++) items[i].id: i,
            };
            // Build only cards in or near the viewport, not the entire history.
            return SliverList.builder(
              itemCount: items.length,
              findChildIndexCallback: (key) =>
                  key is ValueKey<String> ? indexes[key.value] : null,
              itemBuilder: (context, index) {
                final b = items[index];
                return Padding(
                  key: ValueKey(b.id),
                  padding: const EdgeInsets.only(bottom: 18),
                  child: SurfaceCard(
                    child: SanctuaryLayout.mobile(context)
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _MobileBookingHeader(booking: b),
                              const Divider(height: 18),
                              DetailRow('Reference', b.reference),
                              DetailRow('Visitor phone', b.visitorPhoneDisplay),
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                onPressed: () =>
                                    openDestination(context, '/pass/${b.id}'),
                                icon: const Icon(Icons.qr_code, size: 16),
                                label: AppText(
                                  b.upcoming ? 'View pass' : 'View booking',
                                ),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  AppText(
                                    b.reference,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.emerald,
                                    ),
                                  ),
                                  StatusBadge(
                                    b.status.toUpperCase(),
                                    danger: b.status == 'cancelled',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              AppText(
                                VisitClock.dayLabel(b.visitDate),
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 8),
                              AppText(
                                '${b.timeLabel} · ${b.visitors} visitors',
                              ),
                              const SizedBox(height: 8),
                              Text(b.visitorName),
                              const SizedBox(height: 8),
                              InfoLine(
                                Icons.phone_outlined,
                                'Visitor Phone Number',
                                b.visitorPhoneDisplay,
                              ),
                              const SizedBox(height: 18),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    openDestination(context, '/pass/${b.id}'),
                                icon: const Icon(Icons.qr_code),
                                label: AppText(
                                  b.upcoming ? 'View pass' : 'View booking',
                                ),
                              ),
                            ],
                          ),
                  ),
                );
              },
            );
          },
        ),
        if (SanctuaryLayout.mobile(context))
          SliverToBoxAdapter(
            child: OutlinedButton.icon(
              onPressed: () => startVisitorBooking(context),
              icon: const Icon(Icons.calendar_today_outlined, size: 16),
              label: const AppText('Book another visit'),
            ),
          ),
      ],
    );
  }
}

class PassPage extends ConsumerWidget {
  const PassPage({super.key, required this.id, this.success = false});
  final String id;
  final bool success;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
    final publicAsync = ref.watch(publicPassProvider(id));
    final passAsync = (user == null || publicAsync.asData?.value != null)
        ? publicAsync
        : ref.watch(bookingProvider(id));

    final cancelled = passAsync.asData?.value;
    if (SanctuaryLayout.mobile(context) &&
        cancelled != null &&
        cancelled.status == 'cancelled') {
      return PageContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeading('Cancelled booking', eyebrow: 'Booking details'),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusBadge(cancelled.status),
                  const SizedBox(height: 12),
                  Text(
                    VisitClock.dayLabel(cancelled.visitDate),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(cancelled.timeLabel),
                  const Divider(),
                  DetailRow('Reference', cancelled.reference),
                  if (cancelled.visitorName.isNotEmpty)
                    DetailRow('Visitor', cancelled.visitorName),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const MobileCallout(
              'Pass no longer valid',
              'This booking was cancelled. It cannot be used at the entry desk.',
              warning: true,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.go('/my-bookings'),
              child: const AppText('Back to bookings'),
            ),
            OutlinedButton(
              onPressed: () => startVisitorBooking(context),
              child: const AppText('Book another visit'),
            ),
          ],
        ),
      );
    }
    final view = GoRouterState.of(context).uri.queryParameters['view'];
    final record = passAsync.asData?.value;
    if (SanctuaryLayout.mobile(context) &&
        record != null &&
        ((view == 'print' && record.upcoming) ||
            (view == 'options' && user != null && record.canCancel))) {
      return PageContainer(
        width: 660,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeading(
              view == 'print' ? 'Print preview' : 'Booking options',
              eyebrow: view == 'print' ? 'Pass download' : 'Visitor pass',
            ),
            PassCard(booking: record, allowCancel: user != null, view: view),
          ],
        ),
      );
    }
    final showSuccess =
        success &&
        !(SanctuaryLayout.mobile(context) &&
            passAsync.asData?.value?.staffCreated == true);
    return PageContainer(
      width: 660,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showSuccess && SanctuaryLayout.mobile(context))
            Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(
                Icons.check_circle_outline,
                size: 40,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          PageHeading(
            showSuccess
                ? 'Your visit is confirmed'
                : success
                ? 'Visitor pass'
                : 'Your visitor pass',
            subtitle: showSuccess && SanctuaryLayout.mobile(context)
                ? 'Keep your pass ready for the entry desk.'
                : null,
            eyebrow: SanctuaryLayout.mobile(context)
                ? (showSuccess
                      ? null
                      : success
                      ? 'Booking confirmed'
                      : 'Visitor entry')
                : showSuccess
                ? 'We look forward to welcoming you'
                : AppBrand.name,
          ),
          AsyncPanel(
            value: passAsync,
            onRetry: () {
              ref.invalidate(publicPassProvider(id));
              if (user != null) ref.invalidate(bookingProvider(id));
            },
            builder: (booking) => booking == null
                ? const EmptyState(title: 'Booking not found')
                : showSuccess && SanctuaryLayout.mobile(context)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            StatusBadge(booking.status),
                            const SizedBox(height: 10),
                            AppText(
                              VisitClock.dayLabel(booking.visitDate),
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            Text('${booking.timeLabel} IST'),
                            const Divider(),
                            DetailRow('Visitor', booking.visitorName),
                            DetailRow(
                              'Visitor Phone Number',
                              booking.visitorPhoneDisplay,
                            ),
                            DetailRow('Token', booking.tokenLabel),
                            DetailRow('Booking reference', booking.reference),
                            if (booking.staffCreated)
                              DetailRow('Booked by', booking.bookedByDisplay),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () =>
                            openDestination(context, '/booking/${booking.id}'),
                        icon: const Icon(Icons.confirmation_number_outlined),
                        label: const AppText('Open visitor pass'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () => context.go('/my-bookings'),
                        child: const AppText('View all my bookings'),
                      ),
                    ],
                  )
                : PassCard(booking: booking, allowCancel: user != null),
          ),
          if (success && !SanctuaryLayout.mobile(context)) ...[
            const SizedBox(height: 24),
            const NotificationOptIn(),
          ],
          const SizedBox(height: 18),
          if (user != null)
            TextButton(
              onPressed: () => context.go('/my-bookings'),
              child: const AppText('View all my bookings'),
            )
          else
            TextButton.icon(
              onPressed: () => context.go('/'),
              icon: const Icon(Icons.home_outlined),
              label: const AppText('Visit homepage'),
            ),
        ],
      ),
    );
  }
}

class _MobileBookingHeader extends StatelessWidget {
  const _MobileBookingHeader({required this.booking});
  final VisitBooking booking;
  @override
  Widget build(BuildContext context) {
    final b = booking;
    final date = DateTime.parse(b.visitDate);
    final active = b.upcoming;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 58,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? const Color(0xff003527) : const Color(0xfff2f3ef),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Text(
                '${date.day}',
                style: TextStyle(
                  fontSize: 22,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : AppColors.emerald,
                ),
              ),
              Text(
                months[date.month - 1].toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: active
                      ? const Color(0xffc8a96a)
                      : AppColors.emerald.withValues(alpha: .7),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatusBadge(b.status, danger: b.status == 'cancelled'),
              const SizedBox(height: 6),
              AppText(
                VisitClock.dayLabel(b.visitDate),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 2),
              Text(
                "${b.timeLabel} IST · ${b.visitors} ${tr(context, 'visitors')}",
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
