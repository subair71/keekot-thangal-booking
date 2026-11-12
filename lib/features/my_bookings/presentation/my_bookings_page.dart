import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/components.dart';
import '../../../core/widgets/redesign_components.dart';
import '../../../core/utils/visit_clock.dart';
import 'pass_card.dart';
import '../../notifications/presentation/notifications_page.dart';

class MyBookingsPage extends ConsumerStatefulWidget {
  const MyBookingsPage({super.key});
  @override
  ConsumerState<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends ConsumerState<MyBookingsPage> {
  String filter = 'upcoming';
  String? cancelling;
  @override
  Widget build(BuildContext context) => PageContainer(
    width: 1000,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHero(
          'My bookings & passes',
          eyebrow: 'Your visits',
          subtitle: 'Everything you need for your next visit.',
        ),
        SanctuaryChoices<String>(
          options: const {
            'upcoming': 'Upcoming',
            'past': 'Past bookings',
            'cancelled': 'Cancelled',
          },
          value: filter,
          onChanged: (value) => setState(() => filter = value),
        ),
        const SizedBox(height: 24),
        AsyncPanel(
          value: ref.watch(myBookingsProvider),
          onRetry: () => ref.invalidate(myBookingsProvider),
          builder: (bookings) {
            final items = bookings
                .where(
                  (b) => filter == 'cancelled'
                      ? b.status == 'cancelled'
                      : filter == 'past'
                      ? !b.upcoming && b.status != 'cancelled'
                      : b.upcoming,
                )
                .toList();
            if (items.isEmpty) {
              return EmptyState(
                title: filter == 'past'
                    ? 'No past bookings'
                    : filter == 'cancelled'
                    ? 'No cancelled bookings'
                    : 'No upcoming bookings',
                detail: 'Your visits will appear here.',
                action: FilledButton(
                  onPressed: () => context.go('/book'),
                  child: const AppText('Book a visit'),
                ),
              );
            }
            return Column(
              children: [
                for (final b in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: SurfaceCard(
                      child: Column(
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
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, size) {
                              final details = Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    VisitClock.dayLabel(b.visitDate),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.headlineSmall,
                                  ),
                                  const SizedBox(height: 8),
                                  AppText(
                                    '${b.timeLabel} · ${b.visitors} visitors',
                                  ),
                                  const SizedBox(height: 8),
                                  Text(b.visitorName),
                                  Text(
                                    b.visitorPhoneDisplay,
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              );
                              final actions = Wrap(
                                spacing: 12,
                                runSpacing: 10,
                                children: [
                                  FilledButton.icon(
                                    onPressed: () =>
                                        context.go('/pass/${b.id}'),
                                    icon: const Icon(Icons.qr_code, size: 18),
                                    label: AppText(
                                      b.upcoming ? 'View pass' : 'View booking',
                                    ),
                                  ),
                                  if (b.canCancel)
                                    OutlinedButton(
                                      onPressed: cancelling != null
                                          ? null
                                          : () async {
                                              if (!await confirmDialog(
                                                    context,
                                                    'Cancel this visit?',
                                                    'Your places will become available to other visitors.',
                                                    confirmLabel:
                                                        'Cancel visit',
                                                  ) ||
                                                  !mounted) {
                                                return;
                                              }
                                              setState(() => cancelling = b.id);
                                              try {
                                                await ref
                                                    .read(
                                                      bookingRepositoryProvider,
                                                    )
                                                    .cancel(
                                                      b.id,
                                                      'Cancelled by visitor',
                                                    );
                                                ref.invalidate(
                                                  availabilityProvider(
                                                    b.visitDate,
                                                  ),
                                                );
                                              } catch (e) {
                                                if (context.mounted) {
                                                  showMessage(
                                                    context,
                                                    failureMessage(e),
                                                  );
                                                }
                                              } finally {
                                                if (mounted) {
                                                  setState(
                                                    () => cancelling = null,
                                                  );
                                                }
                                              }
                                            },
                                      child: AppText(
                                        cancelling == b.id
                                            ? 'Cancelling…'
                                            : 'Cancel booking',
                                      ),
                                    ),
                                ],
                              );
                              return size.maxWidth >= 700
                                  ? Row(
                                      children: [
                                        Expanded(child: details),
                                        actions,
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        details,
                                        const SizedBox(height: 18),
                                        actions,
                                      ],
                                    );
                            },
                          ),
                        ],
                      ),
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

    final pass = AsyncPanel(
      value: passAsync,
      onRetry: () {
        ref.invalidate(publicPassProvider(id));
        if (user != null) ref.invalidate(bookingProvider(id));
      },
      builder: (booking) => booking == null
          ? const EmptyState(title: 'Booking not found')
          : PassCard(booking: booking, allowCancel: user != null),
    );
    final introduction = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (success) ...[
          const Align(
            alignment: Alignment.centerLeft,
            child: CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.mint,
              child: Icon(Icons.check, size: 32, color: AppColors.emerald),
            ),
          ),
          const SizedBox(height: 24),
        ],
        PageHeading(
          success ? 'Your visit is confirmed' : 'Your visitor pass',
          subtitle:
              'Keep your pass ready when you arrive. Please dress respectfully and silence your phone during your visit.',
        ),
        const BookingProgress(current: 2),
        const SizedBox(height: 24),
        if (success) const NotificationOptIn(),
        const SizedBox(height: 18),
        TextButton.icon(
          onPressed: () => context.go(user != null ? '/my-bookings' : '/'),
          icon: const Icon(Icons.arrow_back),
          label: AppText(
            user != null ? 'View all my bookings' : 'Visit homepage',
          ),
        ),
      ],
    );
    return PageContainer(
      width: 1100,
      child: LayoutBuilder(
        builder: (context, size) => size.maxWidth >= 800
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: introduction),
                  const SizedBox(width: 48),
                  SizedBox(width: 440, child: pass),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (success)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 18),
                      child: Icon(
                        Icons.check_circle_outline,
                        size: 48,
                        color: AppColors.emerald,
                      ),
                    ),
                  PageHeading(
                    success ? 'Your visit is confirmed' : 'Your visitor pass',
                  ),
                  pass,
                  if (success) ...[
                    const SizedBox(height: 24),
                    const NotificationOptIn(),
                  ],
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () =>
                        context.go(user != null ? '/my-bookings' : '/'),
                    child: AppText(
                      user != null ? 'View all my bookings' : 'Visit homepage',
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
