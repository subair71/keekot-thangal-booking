import '../../../core/widgets/visitor_design.dart';
import '../../nikah/presentation/nikah_widgets.dart';
import '../../booking/presentation/visit_notice_dialog.dart';

import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/components.dart';
import '../../../core/utils/visit_clock.dart';
import 'pass_card.dart';
import 'pass_guide_button.dart';
import 'cancel_visit_button.dart';
import '../../notifications/presentation/notifications_page.dart';

class MyBookingsPage extends ConsumerStatefulWidget {
  const MyBookingsPage({super.key});
  @override
  ConsumerState<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends ConsumerState<MyBookingsPage> {
  bool past = false;
  @override
  Widget build(BuildContext context) => PageContainer(
    width: 1000,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (SanctuaryLayout.mobile(context))
          AppText('My Bookings', style: VisitorInk.title(24))
        else
          const PageHeading(
            'My bookings & passes',
            eyebrow: 'Your visits',
            subtitle: 'Everything you need for your next visit.',
          ),
        if (!SanctuaryLayout.mobile(context)) const NikahHomeCard(),
        SanctuaryChoices<bool>(
          options: const {false: 'Upcoming', true: 'Past bookings'},
          value: past,
          onChanged: (value) => setState(() => past = value),
        ),
        const SizedBox(height: 24),
        AsyncPanel(
          value: ref.watch(myBookingsProvider),
          onRetry: () => ref.invalidate(myBookingsProvider),
          builder: (bookings) {
            final items = bookings
                .where((b) => past ? !b.upcoming : b.upcoming)
                .toList();
            if (items.isEmpty) {
              return EmptyState(
                title: past ? 'No past bookings' : 'No upcoming bookings',
                detail: 'Your visits will appear here.',
                action: FilledButton(
                  onPressed: () => startVisitorBooking(context),
                  child: const AppText('Book a visit'),
                ),
              );
            }
            return Column(
              children: [
                for (final b in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: SanctuaryLayout.mobile(context)
                        ? Container(
                            decoration: VisitorInk.panel(),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 8,
                              children: [
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    AppText(
                                      b.reference,
                                      style: VisitorInk.body(
                                        12,
                                        VisitorInk.green,
                                        FontWeight.w700,
                                      ),
                                    ),
                                    VisitorPill(
                                      b.status.toUpperCase(),
                                      background: b.upcoming
                                          ? VisitorInk.green
                                          : VisitorInk.muted,
                                    ),
                                  ],
                                ),
                                Text(
                                  b.visitorName,
                                  style: VisitorInk.body(
                                    14,
                                    VisitorInk.ink,
                                    FontWeight.w700,
                                  ),
                                ),
                                AppText(
                                  '${VisitClock.dayLabel(b.visitDate)} · ${b.timeLabel}',
                                  style: VisitorInk.body(12, VisitorInk.muted),
                                ),
                                AppText(
                                  '${b.visitors} ${tr(context, b.visitors == 1 ? 'visitor' : 'visitors')} · ${b.visitorPhoneDisplay}',
                                  style: VisitorInk.body(11, VisitorInk.muted),
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: VisitorButton(
                                        b.upcoming
                                            ? 'View pass'
                                            : 'View booking',
                                        () => context.go('/pass/${b.id}'),
                                      ),
                                    ),
                                    if (b.canCancel)
                                      Expanded(
                                        child: CancelVisitButton(booking: b),
                                      ),
                                  ],
                                ),
                                if (b.upcoming) const PassGuideButton(),
                              ],
                            ),
                          )
                        : SurfaceCard(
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
                                  onPressed: () => context.go('/pass/${b.id}'),
                                  icon: const Icon(Icons.qr_code),
                                  label: AppText(
                                    b.upcoming ? 'View pass' : 'View booking',
                                  ),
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

    final mobile = SanctuaryLayout.mobile(context);
    final content = PageContainer(
      width: 660,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (mobile)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppText(
                success ? 'Your visit is confirmed' : 'Your visitor pass',
                textAlign: TextAlign.center,
                style: VisitorInk.title(22, VisitorInk.lightGold),
              ),
            )
          else
            PageHeading(
              success ? 'Your visit is confirmed' : 'Your visitor pass',
              eyebrow: success
                  ? 'We look forward to welcoming you'
                  : 'Keekkott Sayyid Attakoya Thangal Maqam',
            ),
          AsyncPanel(
            value: passAsync,
            onRetry: () {
              ref.invalidate(publicPassProvider(id));
              if (user != null) ref.invalidate(bookingProvider(id));
            },
            builder: (booking) => booking == null
                ? const EmptyState(title: 'Booking not found')
                : PassCard(booking: booking, allowCancel: user != null),
          ),
          if (success) ...[
            const SizedBox(height: 24),
            const NotificationOptIn(),
          ],
          const SizedBox(height: 18),
          if (user != null)
            FilledButton(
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
    return mobile
        ? ColoredBox(color: VisitorInk.deep, child: content)
        : content;
  }
}
