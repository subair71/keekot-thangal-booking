import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import 'quick_booking_card.dart';
import '../../../core/utils/visit_clock.dart';
import '../../booking/presentation/visit_form_state.dart';

/// Keep the home route and its scroll position beneath the booking controls.
Future<void> showHomeBookingSheet(BuildContext context) async {
  final router = GoRouter.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final next = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.ivory,
    constraints: const BoxConstraints(maxWidth: 640),
    routeSettings: const RouteSettings(name: 'home-booking-sheet'),
    builder: (_) => const HomeBookingSheet(),
  );
  if (navigator.mounted && next != null) router.go(next);
}

class HomeBookingSheet extends ConsumerWidget {
  const HomeBookingSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => FractionallySizedBox(
    heightFactor: .9,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: AppText(
                        'Book a visit',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('home-booking-close'),
                    tooltip: tr(context, 'Close'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('home-booking-scroll'),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: AsyncPanel(
                  value: ref.watch(configurationProvider),
                  onRetry: () => ref.invalidate(configurationProvider),
                  builder: (config) => QuickBookingCard(
                    config: config,
                    mobileDesign: MediaQuery.sizeOf(context).width < 768,
                    showViewAll: false,
                    onContinue: () =>
                        Navigator.of(context).pop('/book/confirmation'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class HomeBookingLauncher extends ConsumerWidget {
  const HomeBookingLauncher({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(configurationProvider).asData?.value;
    final selection = ref.watch(visitSelectionProvider);
    final day =
        selection.day ?? config?.dates().firstOrNull ?? VisitClock.today();
    Widget detail(IconData icon, String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.emerald),
          const SizedBox(width: 12),
          Expanded(
            child: AppText(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
          Flexible(
            flex: 2,
            child: AppText(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    return SurfaceCard(
      borderColor: AppColors.gold,
      padding: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_month_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: AppText(
                  'Plan your visit',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          detail(
            Icons.calendar_today_outlined,
            'Date',
            VisitClock.dayLabel(day),
          ),
          if (config != null)
            detail(
              Icons.schedule_outlined,
              'Duration',
              '${config.slotDurationMinutes} minutes · India time',
            ),
          detail(Icons.people_outline, 'Visitors', '${selection.visitors}'),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const ValueKey('home-booking-open'),
            onPressed: () => showHomeBookingSheet(context),
            icon: const Icon(Icons.arrow_forward),
            label: const AppText('View available times'),
          ),
          if (config != null) ...[
            const SizedBox(height: 16),
            AppText(
              '${config.hoursForDate(day)} · Chavakkad, Kerala',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}
